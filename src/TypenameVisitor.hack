/** type-visitor is MIT licensed, see /LICENSE. */
namespace HTL\TypeVisitor;

use namespace HH\Lib\{C, Str};
use type ReflectionTypeAlias, UnexpectedValueException;

/**
 * Returns a textual `typename<T>` suitable for embedding in any namespace.
 * (All types that are not auto-imported are fully qualified.)
 */
final class TypenameVisitor implements TypeDeclVisitor<string, string> {
  /** Integer keys require a nonnull class-constant name from this callback. */
  const type TShapeKeyNamer = (function(?string, arraykey)[]: ?string);
  private this::TShapeKeyNamer $shapeKeyNamer;

  /**
   * @option 'closed_shape_suffix' will be placed immediately before the closing
   *         paren of a closed shape, so `shape('x' => int, here)`.
   */
  public function __construct(
    ?this::TShapeKeyNamer $shape_key_namer = null,
    private shape(?'closed_shape_suffix' => string /*_*/) $options = shape(),
  )[] {
    $this->shapeKeyNamer = $shape_key_namer ?? ($_, $_)[] ==> null;
  }

  public function panic(string $message)[]: string {
    throw new UnexpectedValueException($message);
  }

  public function unsupportedType(string $type_name)[]: string {
    throw new UnexpectedValueException($type_name);
  }

  public function shapeField(
    ?string $parent_shape_name,
    arraykey $key,
    bool $_is_class_constant,
    bool $is_optional,
    string $type,
  )[]: string {
    $name = ($this->shapeKeyNamer)($parent_shape_name, $key);
    if ($name is null && $key is int) {
      throw new UnexpectedValueException(Str\format(
        'Integer shape key %d requires a shape key namer returning a class constant.',
        $key,
      ));
    }

    return Str\format(
      '%s%s => %s',
      $is_optional ? '?' : '',
      $name ?? _Private\shape_key_literal($key as string),
      $type,
    );
  }

  public function arraykey(TAlias $alias)[]: string {
    return $this->aliasOr($alias, 'arraykey');
  }

  public function bool(TAlias $alias)[]: string {
    return $this->aliasOr($alias, 'bool');
  }

  public function class(
    TAlias $alias,
    string $classname,
    vec<string> $generics,
  )[]: string {
    $classname = '\\'.$classname;
    return $this->aliasOr(
      $alias,
      C\is_empty($generics)
        ? $classname
        : Str\format('%s<%s>', $classname, Str\join($generics, ', ')),
    );
  }

  public function dict(TAlias $alias, string $key, string $value)[]: string {
    return $this->aliasOr($alias, Str\format('dict<%s, %s>', $key, $value));
  }

  public function dynamic(TAlias $alias)[]: string {
    return $this->aliasOr($alias, 'dynamic');
  }

  public function enum(TAlias $alias, string $classname)[]: string {
    return $this->aliasOr($alias, $this->class($alias, $classname, vec[]));
  }

  public function float(TAlias $alias)[]: string {
    return $this->aliasOr($alias, 'float');
  }

  public function int(TAlias $alias)[]: string {
    return $this->aliasOr($alias, 'int');
  }

  public function interface(
    TAlias $alias,
    string $classname,
    vec<string> $generics,
  )[]: string {
    return $this->aliasOr($alias, $this->class($alias, $classname, $generics));
  }

  public function keyset(TAlias $alias, string $inner)[]: string {
    return $this->aliasOr($alias, Str\format('keyset<%s>', $inner));
  }

  public function mixed(TAlias $alias)[]: string {
    return $this->aliasOr($alias, 'mixed');
  }

  public function nonnull(TAlias $alias)[]: string {
    return $this->aliasOr($alias, 'nonnull');
  }

  public function noreturn(TAlias $alias)[]: string {
    return $this->aliasOr($alias, 'noreturn');
  }

  public function nothing(TAlias $alias)[]: string {
    return $this->aliasOr($alias, 'nothing');
  }

  public function null(TAlias $alias)[]: string {
    return $this->aliasOr($alias, 'null');
  }

  public function nullable(TAlias $alias, string $inner)[]: string {
    $alias_name = $alias['alias'];

    if ($alias_name is null) {
      return '?'.$inner;
    }

    $rt = new ReflectionTypeAlias($alias_name);
    $base = $this->aliasOr($alias, $inner);
    return $rt->getTypeStructure()['nullable'] ?? false
      |> $$ === true ? $base : '?'.$base;
  }

  public function num(TAlias $alias)[]: string {
    return $this->aliasOr($alias, 'num');
  }

  public function resource(TAlias $alias)[]: string {
    return $this->aliasOr($alias, 'resource');
  }

  public function shape(
    TAlias $alias,
    vec<string> $fields,
    bool $is_open,
  )[]: string {
    $fields[] = $is_open ? '...' : $this->options['closed_shape_suffix'] ?? '';
    return $this->aliasOr(
      $alias,
      Str\join($fields, ", \n") |> Str\format("shape(\n%s)", $$),
    );
  }

  public function string(TAlias $alias)[]: string {
    return $this->aliasOr($alias, 'string');
  }

  public function trait(
    TAlias $alias,
    string $classname,
    vec<string> $generics,
  )[]: string {
    return $this->aliasOr($alias, $this->class($alias, $classname, $generics));
  }

  public function tuple(TAlias $alias, vec<string> $elements)[]: string {
    return
      $this->aliasOr($alias, Str\format('(%s)', Str\join($elements, ', ')));
  }

  public function vec(TAlias $alias, string $inner)[]: string {
    return $this->aliasOr($alias, Str\format('vec<%s>', $inner));
  }

  public function vecOrDict(TAlias $alias, vec<string> $inner)[]: string {
    return $this->aliasOr(
      $alias,
      Str\format('vec_or_dict<%s>', Str\join($inner, ', ')),
    );
  }

  public function void(TAlias $alias)[]: string {
    return $this->aliasOr($alias, 'void');
  }

  private function aliasOr(TAlias $alias, string $alternative)[]: string {
    $name = $alias['alias'];
    if ($name is null) {
      return $alternative;
    }

    $typevars = (new ReflectionTypeAlias($name))->getTypeStructure()['typevars']
      ?? '';
    // HHVM can retain arguments from an underlying generic alias.
    if ($typevars === '') {
      return '\\'.$name;
    }

    $arguments = $alias['typevar_types'] ?? dict[];
    if (C\is_empty($arguments)) {
      throw new UnexpectedValueException(Str\format(
        'Cannot render generic alias %s: HHVM did not retain its type arguments.',
        $name,
      ));
    }

    $typevars = $typevars as string;
    $rendered = vec[];
    foreach (Str\split($typevars, ',') as $parameter) {
      // Rendering alias arguments does not change the main traversal's IDs.
      $counter = 0;
      $rendered[] = _Private\visit(
        $this,
        _Private\clean($arguments[$parameter]),
        inout $counter,
      );
    }
    return Str\format('\\%s<%s>', $name, Str\join($rendered, ', '));
  }
}
