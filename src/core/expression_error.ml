type expr_err =
  | EmptyRay
  | NonConstantRayHeader of string
  | InvalidBan of string
  | InvalidRaylist of string
  | InvalidDeclaration of string
  | InvalidMacroArgument of string
  | MacroArityMismatch of
      { name : string
      ; given : int
      ; expected : int list
      }
  | MacroExpansionTooDeep of
      { name : string
      ; limit : int
      }
  | InvalidBanStructure of string
  | MisplacedStatic of string
  | MisplacedCall of string
  | StaticOnObject
  | StaticOnMacro
  | CircularImport of string
  | FileLoadError of
      { filename : string
      ; message : string
      }
