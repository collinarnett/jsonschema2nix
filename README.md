# jsonschema2nix

> **Disclaimer:** This project was vibecoded.

Convert any [JSON Schema](https://json-schema.org/) (Draft-07) into Nix module option declarations (`lib.mkOption` with `lib.types.*`).

## Usage

```bash
# From stdin
curl -sL https://json.schemastore.org/claude-code-settings.json \
  | jsonschema2nix --skip '$schema'

# From a file
jsonschema2nix --skip '$schema' schema.json
```

`--skip KEY` omits a top-level key from the output. Most schemas include a `$schema` metadata field that isn't a real configuration option — `--skip '$schema'` prevents it from becoming a `lib.mkOption`. The flag is repeatable.

Output is a Nix expression `{ lib }: { ... }` ready to import into any module system consumer (flake-parts, NixOS, home-manager, standalone `lib.evalModules`).

```nix
# Example output
{ lib }:
  {
    model = lib.mkOption {
      type = lib.types.nullOr (lib.types.str);
      default = null;
      description = "Override the default model used by Claude Code.";
    };
    effortLevel = lib.mkOption {
      type = lib.types.nullOr (lib.types.enum [ "low" "medium" "high" ]);
      default = null;
      description = "Control adaptive reasoning effort.";
    };
    permissions = lib.mkOption {
      type = lib.types.submodule {
        options = {
          allow = lib.mkOption {
            type = lib.types.nullOr (lib.types.listOf (lib.types.str));
            default = null;
          };
          # ...
        };
      };
      default = {};
    };
  }
```

## Type mapping

| JSON Schema | Nix type |
|---|---|
| `type: string` | `types.str` |
| `type: string` + `enum` | `types.enum [ ... ]` |
| `type: string` + `const` | `types.enum [ "val" ]` |
| `type: boolean` | `types.bool` |
| `type: integer` | `types.int` |
| `type: number` | `types.number` |
| `type: array` + `items` | `types.listOf <item type>` |
| `type: object` + `properties` | `types.submodule { ... }` |
| `type: object` + `additionalProperties` | `types.attrsOf <value type>` |
| `type: object` + `patternProperties` | `types.attrsOf <value type>` |
| `anyOf` | `types.anything` |
| `$ref` | resolved and inlined |

Leaf options are wrapped with `types.nullOr` and `default = null` so unset values are omitted from serialized output. Submodule options get `default = {}`.

## Building

```bash
nix build
```

## Testing

Golden tests compare tool output against committed reference files:

```bash
nix build  # tests run as part of the build
```

Round-trip validation uses `check-jsonschema` as an independent oracle to verify generated Nix options produce JSON that the original schema accepts:

```bash
nix shell nixpkgs#check-jsonschema -c bash test/roundtrip.sh
```

## How it works

The tool is a Haskell pipeline:

1. **Parse** — JSON Schema → `Schema` ADT via aeson
2. **Resolve** — inline `$ref` references from `$defs` (with cycle detection)
3. **Transform** — `Schema` → `NixType` intermediate representation
4. **Render** — `NixType` → hnix `NExpr` AST → Nix source text via `Nix.Pretty`

Using [hnix](https://github.com/haskell-nix/hnix) for rendering guarantees syntactically valid Nix output by construction.

## License

MIT
