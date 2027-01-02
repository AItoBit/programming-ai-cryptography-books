{-# LANGUAGE DeriveGeneric, OverloadedStrings #-}
import Data.Aeson
import qualified Data.ByteString.Lazy.Char8 as B
import Data.Int (Int32)
import Data.List (intercalate)
import GHC.Generics (Generic)
import Text.Read (readMaybe)

data Record = Record { key :: String, groups :: [[Int32]] }
  deriving (Generic, Eq, Show)
instance FromJSON Record
instance ToJSON Record

asciiKey :: String -> Bool
asciiKey k = not (null k) && all (\x -> x >= 'a' && x <= 'z') k

split :: Char -> String -> [String]
split sep xs = case break (== sep) xs of
    (prefix, []) -> [prefix]
    (prefix, _ : rest) -> prefix : split sep rest

wire :: Record -> String
wire (Record k gs) = intercalate "|" (k : show (length gs) : map (intercalate "," . map show) gs)

unwire :: String -> Maybe Record
unwire input = case split '|' input of
    k : count : gs | asciiKey k && count == show (length gs) ->
        Record k <$> traverse group gs
    _ -> Nothing
  where
    group "" = Just []
    group value = traverse readMaybe (split ',' value)

process :: B.ByteString -> B.ByteString
process line = case eitherDecode line of
    Right value | asciiKey (key value) && unwire (wire value) == Just value ->
        encode (value, wire value)
    _ -> "null"

main :: IO ()
main = B.interact (B.unlines . map process . B.lines)
