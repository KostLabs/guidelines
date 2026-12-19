---
name: kostlabs-go-style
description: KostLabs Go coding style — naming, file and package layout, formatting, error handling, enums, defer and named returns. Use whenever writing, editing or refactoring Go code (.go files) in a KostLabs project, or when asked to make Go code follow the KostLabs / practices.kostlabs.org guidelines.
---

# KostLabs Go Style

Apply these rules to all Go code you write or change. They extend `gofmt`, Effective Go and `go vet`. They do not replace them. Source: https://practices.kostlabs.org

## Naming

- **Variables**: use `camelCase`. Spell words out (`sandbox`, not `sbx`). Leave out type words (`users`, not `userSlice`; `userCount`, not `numUsers` or `usersInt`). Leave out words the context already gives (inside `UserCount()`, use `count`).
- **One-letter names** only for loop indices (`i`, `j`, `k`) and maths. Write `length, width`, not `l, w`.
- **Functions**: exported ones use `PascalCase` and unexported ones use `camelCase`. Put unexported functions after a `// private` comment, below the exported ones.
- **Structs**: use `PascalCase` with no type suffix: `User`, not `UserStruct`. Fields don't repeat the type name: `ID` and `Name`, not `UserID` and `UserName`.
- **Interfaces**: name them for what they do. A single-method interface takes the method name plus `-er` (`Reader`, `Stringer`). A broader one takes a descriptive noun (`UserRepository`, `PaymentMethod`). **Never use an `I` prefix** (`IUserRepository`).
- **Constants**: use MixedCaps: `MaxLength` and `minPasswordLength`. Never `MAX_LENGTH` or `max_length`.
- **Packages**: short, all lowercase, one unbroken word (`tabwriter`, not `tabWriter` or `tab_writer`). Never `common`, `utils`, `helpers` or similar.
- **No stutter**: a function name must not repeat its package name. Write `user.GetByID(1)`, not `user.GetUserByID(1)`.
- **Getters** have no `Get` prefix: `u.Name()`. **Setters** always use `Set`: `u.SetName(n)`. Don't use `UpdateName` or `ChangeAddress` for plain setters.

## Files and folders

- File names are descriptive snake_case: `user.go`, `user_validations.go`. Don't repeat the layer name (`service/user.go`, not `service/userService.go`).
- Folders are singular layers: `controller/`, `service/`, `repository/`, `model/`, `pkg/`.
- Tests sit next to the code they test, with a `_test.go` suffix (`user_test.go`).

```
project/
├── controller/  user.go  user_test.go
├── service/     user.go  user_test.go
├── repository/  user.go  user_test.go
├── model/       user.go
└── main.go
```

## Formatting

- Put a blank line after a closing `}` when the next line is a `return`, a `var` or any other statement.
- Put a blank line between `case` blocks in a `switch`.
- Write comments only for complex or non-obvious logic.

```go
if condition {
    return
}

var x int
switch x {
case 1:
    fmt.Println("one")

default:
    fmt.Println("other")
}

return x
```

## Error handling

- **Return errors; never `panic`** for recoverable failures.
- **Wrap with context and `%w`** (never `%v`), so callers can use `errors.Is` and `errors.As`:
  ```go
  user, err := userRepository.FindByID(userID)
  if err != nil {
      return nil, fmt.Errorf("finding user by ID failed: %w", err)
  }

  return user, nil
  ```
  Don't return a bare `err` up the stack without context.
- **Use the inline shorthand** when the call returns only an error:
  ```go
  if err := someFunction(); err != nil {
      return err
  }
  ```
- Name error variables `err`.

## Enumerations

Define enums in the model layer (for example a `model` or `enum` package) as a **named type** with typed constants. Prefix the constants with the type name and expose a list of values:

```go
type Coverage string

const (
    CoverageMostSegments      Coverage = "MOST_SEGMENTS"
    CoverageAtLeastOneSegment Coverage = "AT_LEAST_ONE_SEGMENT"
    CoverageAllSegments       Coverage = "ALL_SEGMENTS"
)

var Coverages = []string{
    string(CoverageMostSegments),
    string(CoverageAtLeastOneSegment),
    string(CoverageAllSegments),
}
```

Never use untyped string constants such as `const MostSegments = "MOST_SEGMENTS"`.

## Defer

- Use `defer` for cleanup right after acquiring a resource: `defer f.Close()`, unlocking, ending spans.
- **Never `defer` inside a loop.** Deferred calls only run when the function returns. Move the loop body into its own function and defer there.
- Deferred calls run in LIFO order, so acquire A then B and they release B then A.

## Named return values

- Avoid named returns. The one exception is a `defer` that has to change the returned error:
  ```go
  func queryUser(id int) (user *User, err error) {
      defer func() {
          if err != nil {
              err = fmt.Errorf("queryUser %d: %w", id, err)
          }
      }()

      user, err = db.FindUser(id)
      return user, err
  }
  ```
- **Never use naked `return`.** Always list the returned values.

## Before you finish

- [ ] `gofmt` / `goimports` is clean and `go vet ./...` passes
- [ ] No `I`-prefixed interfaces, `SCREAMING_CASE` constants, `utils` or `common` packages, or package stutter
- [ ] Every error is returned with `%w` and context, with no `panic`
- [ ] No `defer` in loops and no naked returns
- [ ] Blank lines after `}` blocks and between `case`s
