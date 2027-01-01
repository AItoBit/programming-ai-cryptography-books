module Main where

import Control.Monad (when)
import Control.Monad.State.Strict
import Data.List (find)
import Data.Char (isAsciiLower, isAsciiUpper)
import qualified Data.Set as Set

data Expr = LitInt | LitBool | Name String | Fn String Expr | Call Expr Expr
          | Let String Expr Expr | Pair Expr Expr | If Expr Expr Expr
data S = Atom String | Group [S]
data T = I | B | V Int | A T T | P T T deriving Eq
type Scheme = (Set.Set Int, T)
type Env = [(String, Scheme)]
type Infer = StateT (Int, [(Int,T)]) (Either String)

lexical :: String -> [String]
lexical = words . concatMap (\c -> if c == '(' || c == ')' then [' ',c,' '] else [c])

readOne :: [String] -> Either String (S,[String])
readOne [] = Left "syntax"
readOne (")":_) = Left "syntax"
readOne ("(":tailTokens) = gather [] tailTokens
  where
    gather _ [] = Left "syntax"
    gather acc (")":rest) = Right (Group (reverse acc),rest)
    gather acc tokens = do
      (node,rest) <- readOne tokens
      gather (node:acc) rest
readOne (w:ws) = Right (Atom w,ws)

letter :: Char -> Bool
letter c = c == '_' || isAsciiLower c || isAsciiUpper c

digit :: Char -> Bool
digit c = '0' <= c && c <= '9'

identifier :: String -> Bool
identifier [] = False
identifier s@(c:cs) = letter c && all (\a -> letter a || digit a) cs &&
  s `notElem` ["true","false","fn","call","let","pair","if"]

decode :: S -> Either String Expr
decode (Atom s)
  | s == "true" || s == "false" = Right LitBool
  | not (null s) && all digit s = Right LitInt
  | identifier s = Right (Name s)
decode (Group [Atom "fn",Atom x,b]) | identifier x = Fn x <$> decode b
decode (Group [Atom "call",f,x]) = Call <$> decode f <*> decode x
decode (Group [Atom "let",Atom x,a,b]) | identifier x = Let x <$> decode a <*> decode b
decode (Group [Atom "pair",a,b]) = Pair <$> decode a <*> decode b
decode (Group [Atom "if",q,y,n]) = If <$> decode q <*> decode y <*> decode n
decode _ = Left "syntax"

fresh :: Infer T
fresh = do
  (i, equations) <- get
  put (i+1, equations)
  return (V i)

normalize :: [(Int,T)] -> T -> T
normalize eqs t@(V i) = maybe t (normalize eqs) (lookup i eqs)
normalize eqs (A x y) = A (normalize eqs x) (normalize eqs y)
normalize eqs (P x y) = P (normalize eqs x) (normalize eqs y)
normalize _ t = t

current :: T -> Infer T
current t = do
  (_,eqs) <- get
  return (normalize eqs t)

free :: T -> Set.Set Int
free (V i) = Set.singleton i
free (A x y) = Set.union (free x) (free y)
free (P x y) = Set.union (free x) (free y)
free _ = Set.empty

bindVar :: Int -> T -> Infer ()
bindVar i t = do
  when (Set.member i (free t)) (lift (Left "occurs"))
  modify (\(next,eqs) -> (next,(i,t):eqs))

unify :: T -> T -> Infer ()
unify x y = do
  u <- current x
  v <- current y
  case (u,v) of
    _ | u == v -> return ()
    (V i,t) -> bindVar i t
    (t,V i) -> bindVar i t
    (A a b,A c d) -> unify a c >> unify b d
    (P a b,P c d) -> unify a c >> unify b d
    _ -> lift (Left "mismatch")

generalize :: Env -> T -> Infer Scheme
generalize env raw = do
  t <- current raw
  environmentVars <- mapM (\(_, (bound,body)) -> do
      result <- current body
      return (free result `Set.difference` bound)) env
  return (free t `Set.difference` Set.unions environmentVars,t)

instantiate :: Scheme -> Infer T
instantiate (bound, body) = do
  t <- current body
  actual <- mapM (const fresh) (Set.toAscList bound)
  let replacements = zip (Set.toAscList bound) actual
      visit v@(V i) = maybe v id (lookup i replacements)
      visit (A l r) = A (visit l) (visit r)
      visit (P l r) = P (visit l) (visit r)
      visit v = v
  return (visit t)

infer :: Env -> Expr -> Infer T
infer _ LitInt = return I
infer _ LitBool = return B
infer env (Name x) = case find ((==x) . fst) env of
  Just (_,s) -> instantiate s
  Nothing -> lift (Left "unbound")
infer env (Fn x e) = do
  t <- fresh
  r <- infer ((x,(Set.empty,t)):env) e
  return (A t r)
infer env (Call f v) = do
  t <- infer env f
  a <- infer env v
  r <- fresh
  unify t (A a r)
  return r
infer env (Let x rhs body) = do
  t <- infer env rhs
  s <- generalize env t
  infer ((x,s):env) body
infer env (Pair a b) = P <$> infer env a <*> infer env b
infer env (If q y n) = do
  predTy <- infer env q
  unify predTy B
  yes <- infer env y
  no <- infer env n
  unify yes no
  return yes

render :: T -> String
render t = evalState (go t) []
  where
    go :: T -> State [(Int,Int)] String
    go I = return "Int"
    go B = return "Bool"
    go (V v) = do
      seen <- get
      case lookup v seen of
        Just i -> return ("t" ++ show i)
        Nothing -> do
          let i = length seen
          put ((v,i):seen)
          return ("t" ++ show i)
    go (A a b) = binary "->" a b
    go (P a b) = binary "*" a b
    binary op a b = do
      l <- go a
      r <- go b
      return ("(" ++ l ++ op ++ r ++ ")")

report :: String -> String
report line = either ("error:" ++) (("ok:" ++) . render) $ do
  when (any (>= '\128') line) (Left "syntax")
  let tokens = lexical line
  when (length tokens > 500) (Left "syntax")
  (tree,rest) <- readOne tokens
  when (not (null rest)) (Left "syntax")
  expr <- decode tree
  evalStateT (infer [] expr >>= current) (0,[])

main :: IO ()
main = interact (unlines . map report . lines)

