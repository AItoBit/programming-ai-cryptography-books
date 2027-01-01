module Main (main) where

import Control.Monad (forM_, unless)
import Data.List (nub)

data Expr = Lit Integer | Var Int | Add Expr Expr | Bind Expr Expr
  deriving (Eq, Show)

-- Environments are total functions. The generator below independently
-- restricts variables to the finite number of available bindings.
type Env = Int -> Integer

extend :: a -> (Int -> a) -> Int -> a
extend headValue tailValues index
  | index == 0 = headValue
  | otherwise = tailValues (index - 1)

eval :: Env -> Expr -> Integer
eval _ (Lit value) = value
eval env (Var index) = env index
eval env (Add left right) = eval env left + eval env right
eval env (Bind rhs body) = eval (extend (eval env rhs) env) body

rename :: (Int -> Int) -> Expr -> Expr
rename _ (Lit value) = Lit value
rename r (Var index) = Var (r index)
rename r (Add left right) = Add (rename r left) (rename r right)
rename r (Bind rhs body) =
  Bind (rename r rhs) (rename (extend 0 ((+ 1) . r)) body)

subst :: (Int -> Expr) -> Expr -> Expr
subst _ (Lit value) = Lit value
subst s (Var index) = s index
subst s (Add left right) = Add (subst s left) (subst s right)
subst s (Bind rhs body) =
  Bind (subst s rhs) (subst (extend (Var 0) (rename (+ 1) . s)) body)

inline :: Expr -> Expr -> Expr
inline rhs = subst (extend rhs Var)

wellScoped :: Int -> Expr -> Bool
wellScoped _ (Lit _) = True
wellScoped depth (Var index) = index >= 0 && index < depth
wellScoped depth (Add left right) = wellScoped depth left && wellScoped depth right
wellScoped depth (Bind rhs body) = wellScoped depth rhs && wellScoped (depth + 1) body

data Eff = Tick | Value Integer | Get Int | Plus Eff Eff | Let Eff Eff

execute :: Env -> Integer -> Eff -> (Integer, Integer)
execute _ ticks Tick = (ticks, ticks + 1)
execute _ ticks (Value value) = (value, ticks)
execute env ticks (Get index) = (env index, ticks)
execute env ticks (Plus left right) =
  let (a, next) = execute env ticks left
      (b, final) = execute env next right
  in (a + b, final)
execute env ticks (Let rhs body) =
  let (value, next) = execute env ticks rhs
  in execute (extend value env) next body

atom :: Int -> [Expr]
atom depth = map (Lit . toInteger) [-2 :: Int, 0, 3] ++ map Var [0 .. depth - 1]

terms :: Int -> [Expr]
terms depth =
  atom depth ++
  [Add x y | x <- atom depth, y <- atom depth] ++
  [Bind x y | x <- atom depth, y <- atom (depth + 1)] ++
  [Bind (Add x y) (Bind z (Add (Var 2) (Var 1))) |
       depth >= 1, x <- atom depth, y <- atom depth, z <- atom (depth + 1)]

check :: String -> Bool -> IO ()
check label success = unless success (fail label)

main :: IO ()
main = do
  let rhsCases = nub (terms 1)
      bodyCases = nub (terms 2)
      environments = [-7, 0, 4, 9]
      outer = extend 9 (const 0)
      capture = Bind (Lit 7) (Var 1)
  forM_ environments $ \value ->
    forM_ rhsCases $ \rhs ->
      forM_ bodyCases $ \body -> do
        let result = inline rhs body
            original = Bind rhs body
            env = extend value (const 0)
        check ("input scope " ++ show original) (wellScoped 1 original)
        check ("transformed scope " ++ show result) (wellScoped 1 result)
        check ("inline value " ++ show (value, rhs, body)) (eval env result == eval env original)
  check "binder removal" (inline (Lit 4) (Add (Var 0) (Var 1)) == Add (Lit 4) (Var 0))
  check "capture avoided" (eval outer (inline (Var 0) capture) == 9)
  check "capture changes meaning" (eval outer (Bind (Lit 7) (Var 0)) == 7)
  check "strict let performs one tick" (execute outer 0 (Let Tick (Plus (Get 0) (Get 0))) == (0, 1))
  check "duplicating an effect changes value and state" (execute outer 0 (Plus Tick Tick) == (1, 2))
  check "unused effect still runs" (execute outer 0 (Let Tick (Value 5)) == (5, 1))
  check "dropping an effect changes state" (execute outer 0 (Value 5) == (5, 0))
  putStrLn ("Pure inlining and scope: " ++ show (length environments * length rhsCases * length bodyCases) ++ " cases")
  putStrLn "Binder removal, capture counterexample, and four effect assertions passed."
