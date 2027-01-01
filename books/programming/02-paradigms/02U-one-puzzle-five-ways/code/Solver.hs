-- Comprehensions describe the product of the domains and its admissible subset.
import Data.Bits (testBit)
import Data.List (intercalate)
import System.Environment (getArgs)

split :: Char -> String -> [String]
split sep input =
  let (headWord, tailWords) = break (== sep) input
  in headWord : case tailWords of
       [] -> []
       (_:rest) -> split sep rest

domain :: Int -> [Int]
domain mask = [v | v <- [0..3], testBit mask v]

solve :: Int -> Int -> Int -> Int -> Int -> [[Int]]
solve ma mb mc clash earlier =
  [[a,b,c] | a <- domain ma, b <- domain mb, c <- domain mc,
   and [not (testBit clash k) || x /= y | (k,x,y) <- [(0,a,b),(1,a,c),(2,b,c)]],
   and [not (testBit earlier k) || x < y |
        (k,x,y) <- [(0,a,b),(1,a,c),(2,b,a),(3,b,c),(4,c,a),(5,c,b)]]]

row :: String -> String
row line = case map read (split ',' line) of
  [ident,ma,mb,mc,clash,earlier] ->
    show ident ++ "," ++ intercalate "|" (map (intercalate ":" . map show) (solve ma mb mc clash earlier))
  _ -> error "fixture needs six fields"

main :: IO ()
main = do
  args <- getArgs
  case args of
    [path] -> readFile path >>= mapM_ (putStrLn . row) . lines
    _ -> ioError (userError "usage: solver FIXTURE")
