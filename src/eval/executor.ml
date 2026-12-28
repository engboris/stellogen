(*
 * executor.ml - Execution engine: maximal diagrams
 *
 * exec returns one star per maximal diagram that contains at least one
 * reactive star. A diagram plugs stars together along dual, unifiable,
 * eligible rays. In one diagram a reactive star occurs at most once and
 * a catalyst any number of times. A diagram is maximal when none of its
 * remaining rays can be linked. It is saturated, and only then a result,
 * when every ray that had a partner in the constellation as written has
 * been linked: a diagram that ends with such a ray still open is stuck
 * and is dropped.
 *
 * Diagrams are grown from a root reactive star, one ray at a time: the
 * first linkable ray of a partial diagram is linked in every possible
 * way (to another ray of the same diagram, to a reactive star not yet
 * in it, to a fresh copy of a catalyst), giving one partial diagram per
 * way. Partial diagrams never fuse with each other, so the result does
 * not depend on the order of the stars. Each diagram is listed once,
 * at its reactive star of least index. A ray holding a non-ground guard
 * (%!) cannot be linked until the guarded position becomes ground.
 *
 * Execution stops with Step_limit after max_steps linking steps: a
 * constellation with infinitely many diagrams does not terminate.
 *)

open Base
open Constellation
open Constellation.StellarRays
open Constellation.Raw

(* ============================================================
   Type Definitions
   ============================================================ *)

(** The partner side of a fusion event *)
type partner_kind =
  | WithCatalyst of int
  | WithReactive of int
  | InternalCut

(** A fusion between a reactive ray and a dual eligible ray *)
type fusion_candidate =
  { source_idx : int
  ; source_ray_idx : int
  ; partner : partner_kind
  ; partner_ray_idx : int
  ; theta : substitution
  }

(** Configuration for execution *)
type exec_config = { mutable var_counter : int }

(** Why a diagram is left out of the result *)
type drop_reason =
  | Stuck of int list
    (* these rays had a partner in the constellation as written and
       stayed unlinked *)
  | ListedElsewhere
(* every way to go on adds a reactive star of smaller index, and the
   resulting diagrams are grown from that star *)

(** Observable events during execution (for tracing) *)
type exec_event =
  | StepStart of
      { step : int
      ; catalysts : constellation
      ; reactives : constellation
      }
  | FusionFound of fusion_candidate
  | StepComplete of
      { step : int
      ; result : constellation
      }
  | DiagramDropped of
      { star : star
      ; reason : drop_reason
      }
  | ExecutionDone of constellation

(** Event handler type *)
type event_handler = exec_event -> unit

(* ============================================================
   Core Fusion Logic
   ============================================================ *)

let fmap_ban ~f = function
  | Ineq (b1, b2) -> Ineq (f b1, f b2)
  | Incomp (b1, b2) -> Incomp (f b1, f b2)

let rays_of_ban = function Ineq (b1, b2) | Incomp (b1, b2) -> [ b1; b2 ]

(** Check if bans are coherent (no contradictions) *)
let coherent_bans bans =
  let inequalities, incompatibles =
    List.fold bans ~init:([], []) ~f:(fun (ineqs, incomps) ban ->
      match ban with
      | Ineq (b1, b2) -> ((b1, b2) :: ineqs, incomps)
      | Incomp (b1, b2) -> (ineqs, (b1, b2) :: incomps) )
  in
  let ineqs_ok =
    List.for_all inequalities ~f:(fun (b1, b2) -> not (equal_ray b1 b2))
  in
  let incomps_ok =
    let rec check = function
      | [] -> true
      | (box, slice) :: rest ->
        let conflict =
          List.exists rest ~f:(fun (b, s) ->
            equal_ray box b && not (equal_ray slice s) )
        in
        (not conflict) && check rest
    in
    check incompatibles
  in
  ineqs_ok && incomps_ok

(** Merge the remaining halves of two stars along a matched ray pair *)
let perform_fusion ~repl1 ~repl2 ~other_rays1 ~other_rays2 ~bans1 ~bans2 ~theta
  : star =
  let rays1 = List.map other_rays1 ~f:repl1 in
  let rays2 = List.map other_rays2 ~f:repl2 in
  let nbans1 = List.map bans1 ~f:(fmap_ban ~f:repl1) in
  let nbans2 = List.map bans2 ~f:(fmap_ban ~f:repl2) in
  { content =
      List.map (rays1 @ rays2) ~f:(fun r -> simplify_guards (subst theta r))
  ; bans = List.map (nbans1 @ nbans2) ~f:(fmap_ban ~f:(subst theta))
  }

(* A ray can enter a fusion only if it is polarised and every guarded
   position in it is ground *)
let candidate_ray r = is_polarised r && ray_eligible r

(** All matches of one renamed source ray against the rays of one partner star
    (a catalyst or a reactive star). Returns (partner_ray_idx,
    other_partner_rays, theta) per match. *)
let find_partner_matches ~repl1 ~repl2 (source_ray : ray) (partner : star) :
  (int * ray list * substitution) list =
  let rec scan idx before = function
    | [] -> []
    | r :: rest when not (candidate_ray r) -> scan (idx + 1) (r :: before) rest
    | r :: rest -> (
      match raymatcher (repl1 source_ray) (repl2 r) with
      | None -> scan (idx + 1) (r :: before) rest
      | Some theta ->
        let remaining = scan (idx + 1) (r :: before) rest in
        (idx, List.rev before @ rest, theta) :: remaining )
  in
  scan 0 [] partner.content

(* ============================================================
   Partial Diagrams
   ============================================================ *)

(** A diagram under construction, already contracted into one star. [used] holds
    the indices of the reactive stars it contains: each may occur only once in a
    diagram. [must] says, ray by ray, whether the ray had a partner in the
    constellation as written: the diagram is saturated once no such ray is left.
*)
type partial =
  { star : star
  ; used : int list
  ; must : bool list
  }

(** One way of linking the selected ray of a partial diagram *)
type link =
  { grown : partial
  ; ray_idx : int
  ; partner : partner_kind (* WithReactive holds the input index *)
  ; partner_ray_idx : int
  ; theta : substitution
  }

(** What growing a partial diagram by one step gives *)
type expansion =
  | Maximal (* no ray can be linked *)
  | Doomed of int (* this bound ray can never be linked *)
  | Links of link list
(* every link of the first linkable ray *)

(* ============================================================
   Main Execution Loop
   ============================================================ *)

(** Raised when an execution takes more linking steps than [max_steps] *)
exception Step_limit of int

(** Largest number of linking steps one execution may take *)
let max_steps = ref 5_000

let exec ?on_event mcs : constellation =
  let config = { var_counter = 0 } in
  let emit event = Option.iter on_event ~f:(fun handle -> handle (event ())) in

  (* @-marked (seed) stars come first among the reactive stars. Diagrams
     are grown from the reactive stars in that order, so the mark only
     moves a star's diagrams to the front of the result. *)
  let catalysts, seeded, plain =
    List.fold mcs ~init:([], [], []) ~f:(fun (cs, sds, pls) -> function
      | Marked.Catalyst s -> (s :: cs, sds, pls)
      | Marked.Seed s -> (cs, s :: sds, pls)
      | Marked.Reactive s -> (cs, sds, s :: pls) )
  in
  let catalysts = List.rev catalysts in
  let reactives = Array.of_list (List.rev seeded @ List.rev plain) in
  let n = Array.length reactives in

  let drop k l = List.filteri l ~f:(fun i _ -> i <> k) in

  (* Whether each ray of a star has a partner in the constellation as
     written: a dual, unifiable ray in another star, in a fresh copy of a
     catalyst, or (for a reactive star) elsewhere in the star itself.
     Guards are ignored here: a guarded ray that never becomes ground
     leaves its diagram stuck. *)
  let has_partner_in (r : ray) (t : star) =
    let repl1, used1 = injective_renaming 0 [ r ] in
    let repl2, _ = injective_renaming used1 t.content in
    List.exists t.content ~f:(fun q ->
      Option.is_some (raymatcher (repl1 r) (repl2 q)) )
  in
  let partners_as_written ~(reactive_idx : int option) (s : star) : bool list =
    List.mapi s.content ~f:(fun k r ->
      is_polarised r
      && ( Option.is_some reactive_idx
           && List.existsi s.content ~f:(fun k2 q ->
             k2 <> k && Option.is_some (raymatcher r q) )
         || List.exists catalysts ~f:(has_partner_in r)
         || Array.existsi reactives ~f:(fun j t ->
           (not (Option.equal Int.equal reactive_idx (Some j)))
           && has_partner_in r t ) ) )
  in
  let reactive_must =
    Array.mapi reactives ~f:(fun i s ->
      partners_as_written ~reactive_idx:(Some i) s )
  in
  let catalyst_must =
    Array.of_list
      (List.map catalysts ~f:(partners_as_written ~reactive_idx:None))
  in

  (* Every fusion of [source_ray] with a ray of one fresh copy of
     [partner]: (partner_ray_idx, theta, fused star) per match *)
  let fuse_with ~source_ray ~other ~bans (partner : star) :
    (int * substitution * star) list =
    let repl1, used1 =
      injective_renaming config.var_counter
        ((source_ray :: other) @ List.concat_map bans ~f:rays_of_ban)
    in
    let repl2, used2 =
      injective_renaming
        (config.var_counter + used1)
        (partner.content @ List.concat_map partner.bans ~f:rays_of_ban)
    in
    find_partner_matches ~repl1 ~repl2 source_ray partner
    |> List.filter_map ~f:(fun (partner_ray_idx, other_partner_rays, theta) ->
      let fused =
        perform_fusion ~repl1 ~repl2 ~other_rays1:other
          ~other_rays2:other_partner_rays ~bans1:bans ~bans2:partner.bans ~theta
      in
      if coherent_bans fused.bans then begin
        config.var_counter <- config.var_counter + used1 + used2;
        Some (partner_ray_idx, theta, fused)
      end
      else None )
  in

  (* Every way to link the first linkable ray of a partial diagram rooted
     at reactive star [root]. A link to a reactive star of smaller index
     than [root] is left out: that diagram is listed at the smaller index. *)
  let expand ~root (p : partial) : expansion =
    let bans = p.star.bans in
    let rec per_ray ray_idx before = function
      | [] -> Maximal
      | r :: rest when not (candidate_ray r) ->
        per_ray (ray_idx + 1) (r :: before) rest
      | r :: rest ->
        let other = List.rev_append before rest in
        (* Another ray of the same diagram: both rays share one scope,
           so no renaming happens *)
        let internal =
          List.filter_mapi other ~f:(fun j r' ->
            if not (candidate_ray r') then None
            else
              match raymatcher r r' with
              | None -> None
              | Some theta ->
                let remaining = List.filteri other ~f:(fun k _ -> k <> j) in
                let fused =
                  { content =
                      List.map remaining ~f:(fun x ->
                        simplify_guards (subst theta x) )
                  ; bans = List.map bans ~f:(fmap_ban ~f:(subst theta))
                  }
                in
                if coherent_bans fused.bans then
                  Some
                    { grown =
                        { p with
                          star = fused
                        ; must = drop j (drop ray_idx p.must)
                        }
                    ; ray_idx
                    ; partner = InternalCut
                    ; partner_ray_idx = (if j < ray_idx then j else j + 1)
                    ; theta
                    }
                else None )
        in
        (* A reactive star that is not in the diagram yet *)
        let listed_elsewhere = ref false in
        let with_reactives =
          List.concat
            (List.init n ~f:(fun j ->
               if List.mem p.used j ~equal:Int.equal then []
               else
                 let fusions =
                   fuse_with ~source_ray:r ~other ~bans reactives.(j)
                 in
                 if j < root then begin
                   if not (List.is_empty fusions) then listed_elsewhere := true;
                   []
                 end
                 else
                   List.map fusions ~f:(fun (partner_ray_idx, theta, star) ->
                     { grown =
                         { star
                         ; used = j :: p.used
                         ; must =
                             drop ray_idx p.must
                             @ drop partner_ray_idx reactive_must.(j)
                         }
                     ; ray_idx
                     ; partner = WithReactive j
                     ; partner_ray_idx
                     ; theta
                     } ) ) )
        in
        (* A fresh copy of a catalyst *)
        let with_catalysts =
          List.concat_mapi catalysts ~f:(fun i c ->
            List.map (fuse_with ~source_ray:r ~other ~bans c)
              ~f:(fun (partner_ray_idx, theta, star) ->
              { grown =
                  { p with
                    star
                  ; must =
                      drop ray_idx p.must
                      @ drop partner_ray_idx catalyst_must.(i)
                  }
              ; ray_idx
              ; partner = WithCatalyst i
              ; partner_ray_idx
              ; theta
              } ) )
        in
        let links = internal @ with_reactives @ with_catalysts in
        if (not (List.is_empty links)) || !listed_elsewhere then Links links
        else if
          (* A bound ray with no partner left, guards and constraints
             set aside: none can appear later, since every ray still to
             come is an instance of a ray tried here. The diagram cannot
             be saturated. *)
          List.nth_exn p.must ray_idx
          && (not
                (List.exists other ~f:(fun r' ->
                   Option.is_some (raymatcher r r') ) ) )
          && (not (List.exists catalysts ~f:(has_partner_in r)))
          && not
               (Array.existsi reactives ~f:(fun j t ->
                  (not (List.mem p.used j ~equal:Int.equal))
                  && has_partner_in r t ) )
        then Doomed ray_idx
        else per_ray (ray_idx + 1) (r :: before) rest
    in
    per_ray 0 [] p.star.content
  in

  (* What a trace shows: the finished diagrams, the partial diagrams of
     the current root, then the reactive stars not grown from yet *)
  let finished = ref [] in
  let view ~root (growing : partial list) =
    List.rev !finished
    @ List.map growing ~f:(fun p -> p.star)
    @ List.init (n - root - 1) ~f:(fun k -> reactives.(root + 1 + k))
  in
  let step = ref 0 in
  for root = 0 to n - 1 do
    let rec grow = function
      | [] -> ()
      | p :: rest -> (
        match expand ~root p with
        | Doomed ray_idx ->
          emit (fun () ->
            DiagramDropped { star = p.star; reason = Stuck [ ray_idx ] } );
          grow rest
        | Maximal ->
          let open_rays =
            List.filter_mapi p.must ~f:(fun k m -> Option.some_if m k)
          in
          if List.is_empty open_rays then finished := p.star :: !finished
          else
            emit (fun () ->
              DiagramDropped { star = p.star; reason = Stuck open_rays } );
          grow rest
        | Links links ->
          let next = List.map links ~f:(fun l -> l.grown) @ rest in
          if List.is_empty links then
            emit (fun () ->
              DiagramDropped { star = p.star; reason = ListedElsewhere } )
          else begin
            Int.incr step;
            if !step > !max_steps then raise (Step_limit !max_steps);
            let source_idx = List.length !finished in
            let first_waiting = source_idx + 1 + List.length rest in
            emit (fun () ->
              StepStart
                { step = !step; catalysts; reactives = view ~root (p :: rest) } );
            List.iter links ~f:(fun l ->
              emit (fun () ->
                FusionFound
                  { source_idx
                  ; source_ray_idx = l.ray_idx
                  ; partner =
                      ( match l.partner with
                      | WithReactive j ->
                        WithReactive (first_waiting + j - root - 1)
                      | other -> other )
                  ; partner_ray_idx = l.partner_ray_idx
                  ; theta = l.theta
                  } ) );
            emit (fun () ->
              StepComplete { step = !step; result = view ~root next } )
          end;
          grow next )
    in
    grow
      [ { star = reactives.(root)
        ; used = [ root ]
        ; must = reactive_must.(root)
        }
      ]
  done;
  let result =
    List.rev !finished
    |> List.filter ~f:(fun s -> not @@ List.is_empty s.content)
  in
  emit (fun () -> ExecutionDone result);
  result
