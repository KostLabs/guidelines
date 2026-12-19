---
name: kostlabs-go-design
description: KostLabs Go design rules and code smells — consumer-side interfaces, interface pollution, `any`, variable shadowing, else-avoidance, generics, struct embedding and SOLID in Go. Use when designing Go types, packages or APIs, adding interfaces or generics, refactoring Go structure, or reviewing Go code for design problems in a KostLabs project.
---

# KostLabs Go Design

Use these rules when you shape Go types, interfaces and package boundaries. Prefer the simplest design that works (KISS). Source: https://practices.kostlabs.org

## Interfaces

**Define interfaces on the consumer side.** Declare an interface in the package that *uses* it, not in the package that implements it. The implementing package exports a concrete type:

```go
package service

type UserRepository interface {
    FindByID(id int) (*model.User, error)
}

type UserService struct {
    repo UserRepository
}

func NewUserService(repo UserRepository) *UserService {
    return &UserService{repo: repo}
}
```

The only exception is an interface that you know many packages need (`context.Context`, `io.Reader`).

**Keep interfaces small (no pollution).** Each interface should list only the methods its consumer calls. Build bigger ones by composition:

```go
type Reader interface{ Read(p []byte) (int, error) }
type Writer interface{ Write(p []byte) (int, error) }
type ReadWriter interface {
    Reader
    Writer
}
```

If an implementation has to stub methods with `errors.New("not implemented")` or `panic`, the interface is too big. Split it.

## Code smells to avoid

- **`any` / `interface{}`**: use it only for formatting or marshalling (`json.Marshal(data any)`). Don't write functions that take `any` and then type-switch on it. Use concrete types, interfaces or constrained generics instead.
- **Variable shadowing**: don't redeclare an outer variable with `:=` in an inner block. Assign to it with `=`, or give the new variable a different name. Run `go vet -vettool=$(which shadow)` or golangci-lint `govet: shadow` when you are unsure.
- **`else` branches**: use guard clauses and early returns instead of `if/else` chains and nesting:
  ```go
  if s1 == "" {
      return "", errors.New("s1 is empty")
  }

  if s2 == "" {
      return "", errors.New("s2 is empty")
  }

  return s1 + s2, nil
  ```
  Never write `if cond { return true } else { return false }`.

## Generics

Use generics only when they remove real duplication *and* keep type safety. If plain types or an interface would do, don't use generics. Constrain type parameters tightly:

```go
type number interface{ int | float64 }

func add[T number](a, b T) T { return a + b }
```

Never use `[T any]` together with `fmt.Sprintf("%v")`, reflection or string parsing to fake polymorphism.

## Embedding

Embed small, focused types to compose behaviour (`logger`, `authenticator`). Avoid:

- fields or methods in the outer type that shadow embedded ones
- needing explicit qualification (`l.userManager.users`) to work around collisions
- deep or many-way embedding where it is unclear which type a method comes from

If you have to qualify embedded members to disambiguate them, use named fields instead.

## SOLID in Go

| Principle | Go rule | Smell |
|---|---|---|
| **SRP** | A struct or function does one thing. `Report.Generate()` and `FileSaver.SaveToFile()` are separate types. | One type that builds, saves and sends |
| **OCP** | Add behaviour by adding new types that satisfy an interface (`PaymentMethod.Pay()`). | `if paymentType == "credit" … else if "paypal"` |
| **LSP** | Every implementation must honour the interface contract. | A method that `panic`s with "not supported" (`Ostrich.Fly()`) |
| **ISP** | Use small, focused interfaces (`Printer`, `Scanner`, `Faxer`). | Implementations stubbing unused methods |
| **DIP** | Depend on interfaces, inject concrete types through constructors. | A struct field typed as a concrete `Database` |

For design patterns (Builder, Factory, and others), see https://refactoring.guru/design-patterns/catalog and pick the simplest one that fits.

## Before you finish

- [ ] Every new interface lives in the package that consumes it and has only the methods that consumer uses
- [ ] No `any` parameters outside marshalling or formatting
- [ ] No shadowed variables and no `else` after a `return`
- [ ] Generics are constrained and actually needed
- [ ] No implementation panics or returns "not implemented" to satisfy an interface
