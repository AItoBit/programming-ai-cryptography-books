-- Pure syntax, with two type-level interpretations of cancellation and state.
import Data.List (stripPrefix)
import System.Environment (getArgs)
import Text.Read (readMaybe)

data Op = Bump Integer | Cancel

decode :: Char -> Maybe Op
decode '+' = Just (Bump 1)
decode '-' = Just (Bump (-1))
decode '!' = Just Cancel
decode _ = Nothing

keep :: Integer -> [Op] -> (Bool, Integer)
keep s [] = (False,s)
keep s (Cancel:_) = (True,s)
keep s (Bump d:tailOps) = keep (s+d) tailOps

discard :: Integer -> [Op] -> Either () Integer
discard s [] = Right s
discard _ (Cancel:_) = Left ()
discard s (Bump d:tailOps) = discard (s+d) tailOps

line :: String -> String
line text =
  let (number,tokens) = break (==',') text
      row = do
        initial <- readMaybe number :: Maybe Integer
        letters <- stripPrefix "," tokens
        if abs initial <= 1000000 && length letters <= 10000 then pure () else Nothing
        ops <- traverse decode letters
        let (cancelled,kept) = keep initial ops
            (abort,rolled) = either (const (True,initial)) (\v -> (False,v)) (discard initial ops)
        if cancelled == abort
          then Just (number ++ "," ++ letters ++ "," ++
                     (if cancelled then "cancel" else "ok") ++ "," ++ show kept ++ "," ++ show rolled)
          else Nothing
  in maybe (error "invalid trace record") id row

main :: IO ()
main = do
  args <- getArgs
  case args of
    [path] -> readFile path >>= mapM_ (putStrLn . line) . lines
    _ -> ioError (userError "usage: effects TRACE")
