module Main (main) where

import qualified Data.ByteString as BS
import qualified Data.Set as Set
import qualified Data.Text as T
import qualified Data.Text.IO as TIO
import Options.Applicative
import System.Exit (exitFailure)
import System.IO (hPutStrLn, stderr)

import Lib (processSchema)

data Options = Options
  { optSkipKeys :: [String]
  , optInput :: Maybe FilePath
  }

optionsParser :: Parser Options
optionsParser =
  Options
    <$> many
      ( strOption
          ( long "skip"
              <> metavar "KEY"
              <> help "Top-level key to omit from output (repeatable)"
          )
      )
    <*> optional
      ( argument
          str
          ( metavar "FILE"
              <> help "Input JSON Schema file (default: stdin)"
          )
      )

main :: IO ()
main = do
  opts <-
    execParser $
      info
        (optionsParser <**> helper)
        ( fullDesc
            <> progDesc "Convert a JSON Schema to Nix module options (lib.mkOption declarations)"
            <> header "jsonschema2nix"
        )
  input <- case optInput opts of
    Just path -> BS.readFile path
    Nothing -> BS.getContents
  let skipKeys = Set.fromList (map T.pack (optSkipKeys opts))
  case processSchema skipKeys input of
    Left err -> do
      hPutStrLn stderr $ "Error: " <> err
      exitFailure
    Right nixSrc -> TIO.putStr nixSrc
