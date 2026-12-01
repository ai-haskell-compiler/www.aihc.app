{-# LANGUAGE AllowAmbiguousTypes, DataKinds, FlexibleInstances #-}
{-# LANGUAGE KindSignatures, ScopedTypeVariables, TypeApplications #-}
{-# LANGUAGE TypeFamilies, UndecidableInstances #-}
import Data.Kind (Type)
import Data.Proxy
import GHC.TypeLits

-- A format is a list of pieces: literal text, a %s, or a %d.
data Piece = Lit Symbol | Str | Num

-- Parse the format string one character at a time, at compile time.
type family Parse (s :: Symbol) :: [Piece] where
  Parse s = Go (UnconsSymbol s) ""

type family Go (m :: Maybe (Char, Symbol)) (acc :: Symbol) :: [Piece] where
  Go 'Nothing "" = '[]
  Go 'Nothing acc = '[ 'Lit acc]
  Go ('Just '( '%', s)) acc = Flush acc (Spec (UnconsSymbol s))
  Go ('Just '( c, s)) acc = Go (UnconsSymbol s) (AppendSymbol acc (ConsSymbol c ""))

type family Spec (m :: Maybe (Char, Symbol)) :: [Piece] where
  Spec ('Just '( 's', s)) = 'Str ': Parse s
  Spec ('Just '( 'd', s)) = 'Num ': Parse s
  Spec ('Just '( '%', s)) = 'Lit "%" ': Parse s
  Spec m = TypeError ('Text "Unknown format specifier")

type family Flush (acc :: Symbol) (rest :: [Piece]) :: [Piece] where
  Flush "" rest = rest
  Flush acc rest = 'Lit acc ': rest

-- The type of printf follows from the pieces.
type family Printf (ps :: [Piece]) :: Type where
  Printf '[] = String
  Printf ('Lit s ': ps) = Printf ps
  Printf ('Str ': ps) = String -> Printf ps
  Printf ('Num ': ps) = Int -> Printf ps

class Format (ps :: [Piece]) where
  format :: String -> Printf ps

instance Format '[] where
  format acc = acc

instance (KnownSymbol s, Format ps) => Format ('Lit s ': ps) where
  format acc = format @ps (acc ++ symbolVal (Proxy :: Proxy s))

instance Format ps => Format ('Str ': ps) where
  format acc s = format @ps (acc ++ s)

instance Format ps => Format ('Num ': ps) where
  format acc n = format @ps (acc ++ show n)

printf :: forall (fmt :: Symbol). Format (Parse fmt) => Printf (Parse fmt)
printf = format @(Parse fmt) ""

main :: IO ()
main = do
  putStrLn (printf @"%s is %d years old" "Haskell" 36)
  putStrLn (printf @"%d%% of %s" 50 "base")
  putStrLn (printf @"no arguments at all")
  -- printf @"%d" "oops" does not compile: the type says Int.
