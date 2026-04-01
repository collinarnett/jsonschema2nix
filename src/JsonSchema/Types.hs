module JsonSchema.Types
  ( Schema (..)
  , SchemaType (..)
  , AdditionalProps (..)
  , SchemaDoc (..)
  ) where

import Data.Aeson
import Data.Map.Strict (Map)
import qualified Data.Map.Strict as Map
import Data.Text (Text)
import qualified Data.Text as T

-- | Top-level schema document with $defs alongside the root schema.
data SchemaDoc = SchemaDoc
  { docDefs :: Map Text Schema
  , docSchema :: Schema
  }
  deriving (Show)

data SchemaType
  = TString
  | TBool
  | TInteger
  | TNumber
  | TArray
  | TObject
  deriving (Show, Eq)

data AdditionalProps
  = APBool Bool
  | APSchema Schema
  deriving (Show)

data Schema = Schema
  { schemaType :: Maybe SchemaType
  , schemaProperties :: Map Text Schema
  , schemaItems :: Maybe Schema
  , schemaEnum :: Maybe [Value]
  , schemaConst :: Maybe Value
  , schemaAnyOf :: Maybe [Schema]
  , schemaRef :: Maybe Text
  , schemaAdditionalProperties :: Maybe AdditionalProps
  , schemaPatternProperties :: Map Text Schema
  , schemaDescription :: Maybe Text
  , schemaDefault :: Maybe Value
  }
  deriving (Show)

instance FromJSON SchemaType where
  parseJSON = withText "SchemaType" $ \case
    "string" -> pure TString
    "boolean" -> pure TBool
    "integer" -> pure TInteger
    "number" -> pure TNumber
    "array" -> pure TArray
    "object" -> pure TObject
    other -> fail $ "Unknown schema type: " <> T.unpack other

instance FromJSON AdditionalProps where
  parseJSON (Bool b) = pure $ APBool b
  parseJSON v = APSchema <$> parseJSON v

instance FromJSON Schema where
  parseJSON = withObject "Schema" $ \o ->
    Schema
      <$> o .:? "type"
      <*> (o .:? "properties" .!= Map.empty)
      <*> o .:? "items"
      <*> o .:? "enum"
      <*> o .:? "const"
      <*> o .:? "anyOf"
      <*> o .:? "$ref"
      <*> o .:? "additionalProperties"
      <*> (o .:? "patternProperties" .!= Map.empty)
      <*> o .:? "description"
      <*> o .:? "default"

instance FromJSON SchemaDoc where
  parseJSON = withObject "SchemaDoc" $ \o -> do
    defs <- o .:? "$defs" .!= Map.empty
    schema <- parseJSON (Object o)
    pure $ SchemaDoc defs schema
