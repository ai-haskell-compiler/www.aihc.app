{-# LANGUAGE TemplateHaskell #-}
import Language.Haskell.TH

data Planet = Planet { name :: String, moons :: Int, rings :: Bool }

-- reify reads the record at compile time, and the splice writes a
-- function that shows each field with its name.
$(do
    TyConI (DataD _ _ _ _ [RecC con fields] _) <- reify ''Planet
    p <- newName "p"
    let field (f, _, _) = [| $(stringE (nameBase f)) ++ " = " ++ show ($(varE f) $(varE p)) |]
        body = [| $(stringE (nameBase con)) ++ " { " ++ foldr1 (\a b -> a ++ ", " ++ b) $(listE (map field fields)) ++ " }" |]
    fun <- funD (mkName "describe") [clause [varP p] (normalB body) []]
    pure [fun])

-- The compiler finds the primes. The program only prints them.
primes :: [Int]
primes = $(let sieve (n : ns) = n : sieve [m | m <- ns, m `mod` n /= 0]
           in listE (map (litE . integerL) (take 12 (sieve [2 ..]))))

main :: IO ()
main = do
  putStrLn (describe (Planet "Saturn" 146 True))
  putStrLn (describe (Planet "Mars" 2 False))
  print primes
  -- A splice writes the lambda that takes the third of four.
  let third = $(do x <- newName "x"
                   lamE [tupP [if k == 3 then varP x else wildP | k <- [1 .. 4 :: Int]]] (varE x))
  putStrLn (third (1 :: Int, 'b', "the third", True))
