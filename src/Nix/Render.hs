module Nix.Render
  ( renderOptionsExpr
  ) where

import qualified Data.Map.Strict as Map
import Data.Text (Text)

import Nix.Expr.Shorthands (mkList, mkNonRecSet, mkNull, mkParamSet, mkStr, mkSym, (@@), ($=), (==>), (@.))
import Nix.Expr.Types (Binding, NExpr)

import Nix.Types

-- | @lib.types.foo@
libTypes :: Text -> NExpr
libTypes name = (mkSym "lib" @. "types") @. name

-- | @lib.mkOption@
libMkOption :: NExpr
libMkOption = mkSym "lib" @. "mkOption"

-- | Render a NixType to a @lib.types.*@ expression.
renderNixType :: NixType -> NExpr
renderNixType = \case
  NStr -> libTypes "str"
  NBool -> libTypes "bool"
  NInt -> libTypes "int"
  NNumber -> libTypes "number"
  NAnything -> libTypes "anything"
  NEnum vals -> libTypes "enum" @@ mkList (map mkStr vals)
  NListOf inner -> libTypes "listOf" @@ renderNixType inner
  NAttrsOf inner -> libTypes "attrsOf" @@ renderNixType inner
  NSubmodule opts ->
    libTypes "submodule"
      @@ mkNonRecSet ["options" $= renderOptionsSet opts]

-- | Render a map of options to a Nix attribute set of @lib.mkOption@ calls.
renderOptionsSet :: Map.Map Text NixOption -> NExpr
renderOptionsSet =
  mkNonRecSet . map (uncurry renderOptionBinding) . Map.toAscList

renderOptionBinding :: Text -> NixOption -> Binding NExpr
renderOptionBinding name opt = name $= renderOption opt

-- | Render a single option as @lib.mkOption { type = ...; default = ...; }@.
renderOption :: NixOption -> NExpr
renderOption opt =
  libMkOption @@ mkNonRecSet (typeBinding : defaultBinding : descBindings)
  where
    typeBinding =
      "type"
        $= if nixIsLeaf opt
          then libTypes "nullOr" @@ renderNixType (nixType opt)
          else renderNixType (nixType opt)

    defaultBinding =
      "default"
        $= if nixIsLeaf opt
          then mkNull
          else mkNonRecSet []

    descBindings = case nixDesc opt of
      Just desc -> ["description" $= mkStr desc]
      Nothing -> []

-- | Render the complete top-level expression: @{ lib }: { ... }@.
renderOptionsExpr :: Map.Map Text NixOption -> NExpr
renderOptionsExpr opts =
  mkParamSet [("lib", Nothing)] ==> renderOptionsSet opts
