module Nix.Transform
  ( schemaToNixOption
  , schemaToNixType
  ) where

import Data.Aeson (Value (..))
import qualified Data.Map.Strict as Map
import Data.Text (Text)

import JsonSchema.Types
import Nix.Types

-- | Convert a schema to a NixOption with description and leaf/submodule distinction.
schemaToNixOption :: Schema -> NixOption
schemaToNixOption schema =
  let nixT = schemaToNixType schema
      isLeaf = case nixT of
        NSubmodule _ -> False
        _ -> True
   in NixOption
        { nixType = nixT
        , nixDesc = schemaDescription schema
        , nixIsLeaf = isLeaf
        }

-- | Convert a JSON Schema to a NixType.
schemaToNixType :: Schema -> NixType
schemaToNixType schema
  -- anyOf without a concrete type → opaque
  | Just _ <- schemaAnyOf schema
  , Nothing <- schemaType schema =
      NAnything
  -- enum takes priority over type
  | Just vals <- schemaEnum schema =
      NEnum (extractTexts vals)
  -- const as single-value enum
  | Just val <- schemaConst schema =
      NEnum (extractTexts [val])
  -- Dispatch on declared type
  | Just t <- schemaType schema =
      fromSchemaType t schema
  -- No type but has properties → treat as object
  | not (Map.null (schemaProperties schema)) =
      objectType schema
  | otherwise =
      NAnything

fromSchemaType :: SchemaType -> Schema -> NixType
fromSchemaType TString schema = maybe NStr (NEnum . extractTexts) (schemaEnum schema)
fromSchemaType TBool _ = NBool
fromSchemaType TInteger _ = NInt
fromSchemaType TNumber _ = NNumber
fromSchemaType TArray schema = arrayType schema
fromSchemaType TObject schema = objectType schema

arrayType :: Schema -> NixType
arrayType schema = case schemaItems schema of
  Just itemSchema
    | Just _ <- schemaAnyOf itemSchema -> NListOf NAnything
    | otherwise -> NListOf (schemaToNixType itemSchema)
  Nothing -> NListOf NAnything

objectType :: Schema -> NixType
objectType schema
  -- Explicit properties → submodule
  | not (Map.null (schemaProperties schema)) =
      NSubmodule (Map.map schemaToNixOption (schemaProperties schema))
  -- additionalProperties with a schema → attrsOf
  | Just (APSchema apSchema) <- schemaAdditionalProperties schema =
      NAttrsOf (schemaToNixType apSchema)
  -- patternProperties → attrsOf using first pattern's value type
  | not (Map.null (schemaPatternProperties schema)) =
      case Map.elems (schemaPatternProperties schema) of
        (s : _) -> NAttrsOf (schemaToNixType s)
        [] -> NAttrsOf NAnything
  | otherwise =
      NAttrsOf NAnything

extractTexts :: [Value] -> [Text]
extractTexts = concatMap go
  where
    go (String t) = [t]
    go _ = []
