module Nix.Types
  ( NixType (..)
  , NixOption (..)
  ) where

import Data.Map.Strict (Map)
import Data.Text (Text)

-- | Mirrors lib.types.* as Haskell data.
data NixType
  = NStr
  | NBool
  | NInt
  | NNumber
  | NEnum [Text]
  | NListOf NixType
  | NAttrsOf NixType
  | NSubmodule (Map Text NixOption)
  | NAnything
  deriving (Show, Eq)

data NixOption = NixOption
  { nixType :: NixType
  , nixDesc :: Maybe Text
  , nixIsLeaf :: Bool
  -- ^ Leaf options get @nullOr@ wrapping with @default = null@.
  --   Submodule options get bare type with @default = {}@.
  }
  deriving (Show, Eq)
