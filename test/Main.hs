module Main (main) where

import qualified Data.ByteString as BS
import Data.List (sort)
import qualified Data.Set as Set
import Data.Text (Text)
import qualified Data.Text as T
import qualified Data.Text.Encoding as TE
import System.FilePath (dropExtension, takeBaseName, (</>))
import Test.Tasty
import Test.Tasty.Silver

import Lib (processSchema)

main :: IO ()
main = do
  goldenTests <- discoverGoldenTests
  defaultMain $ testGroup "jsonschema2nix" [goldenTests]

goldenDir :: FilePath
goldenDir = "test/golden"

discoverGoldenTests :: IO TestTree
discoverGoldenTests = do
  jsonFiles <- sort <$> findByExtension [".json"] goldenDir
  let tests = map mkGoldenTest jsonFiles
  pure $ testGroup "Golden tests" tests

mkGoldenTest :: FilePath -> TestTree
mkGoldenTest jsonPath =
  goldenVsAction
    testName
    goldenPath
    (runConversion jsonPath)
    id
  where
    testName = takeBaseName jsonPath
    goldenPath = dropExtension jsonPath <> ".golden"

runConversion :: FilePath -> IO Text
runConversion jsonPath = do
  input <- BS.readFile jsonPath
  case processSchema (Set.singleton "$schema") input of
    Left err -> fail $ "jsonschema2nix failed on " <> jsonPath <> ": " <> err
    Right nix -> pure nix
