/** type-visitor is MIT licensed, see /LICENSE. */
namespace HTL\TypeVisitor\Tests;

type MyClassAlias = MyClass;
newtype IntAlias = int;
newtype AlreadyNullableIntAlias = ?int;

type GenericAlias<T> = vec<T>;
newtype GenericNewtype<T> = vec<T>;
newtype Reordered<Ta, Tb as arraykey> = dict<Tb, Ta>;
type Unused<T> = int;
type Nested<T> = GenericNewtype<vec<T>>;
newtype Box<T as arraykey> = T;
type IntBox = Box<int>;
type NullableAlias<T> = ?vec<T>;

newtype IntegerKeyShape = shape(MyClass::ONE => int /*_*/);
