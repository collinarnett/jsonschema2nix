module JsonSchema.Resolve
  ( resolveRefs
  ) where

import Data.Map.Strict (Map)
import qualified Data.Map.Strict as Map
import Data.Set (Set)
import qualified Data.Set as Set
import Data.Text (Text)
import qualified Data.Text as T

import JsonSchema.Types

-- | Resolve all $ref references using the provided $defs map.
--   Tracks visited refs to break cycles.
resolveRefs :: Map Text Schema -> Schema -> Schema
resolveRefs defs = go Set.empty
  where
    go :: Set Text -> Schema -> Schema
    go visited schema = case schemaRef schema of
      Just ref
        | ref `Set.member` visited ->
            -- Cycle detected: drop the ref, treat as opaque
            schema {schemaRef = Nothing}
        | otherwise ->
            case parseRef ref >>= (`Map.lookup` defs) of
              Just resolved -> go (Set.insert ref visited) resolved
              Nothing -> schema
      Nothing ->
        schema
          { schemaProperties = Map.map (go visited) (schemaProperties schema)
          , schemaItems = fmap (go visited) (schemaItems schema)
          , schemaAnyOf = fmap (map (go visited)) (schemaAnyOf schema)
          , schemaAdditionalProperties = fmap (resolveAP visited) (schemaAdditionalProperties schema)
          , schemaPatternProperties = Map.map (go visited) (schemaPatternProperties schema)
          }

    resolveAP :: Set Text -> AdditionalProps -> AdditionalProps
    resolveAP visited (APSchema s) = APSchema (go visited s)
    resolveAP _ ap = ap

    parseRef :: Text -> Maybe Text
    parseRef = T.stripPrefix "#/$defs/"
