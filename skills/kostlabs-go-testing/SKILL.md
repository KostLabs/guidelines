---
name: kostlabs-go-testing
description: KostLabs Go testing conventions — table-driven tests structured as Given / When / Then, descriptive case names, happy and failure paths, tests beside the code. Use when writing, extending or fixing Go tests (_test.go files), or when adding a feature or bug fix to Go code that needs test coverage in a KostLabs project.
---

# KostLabs Go Testing

Tests are first-class code. Every package has tests that check its behaviour. Source: https://practices.kostlabs.org

## Rules

1. **Location**: put `user_test.go` next to `user.go`, in the same folder.
2. **Table-driven**: cover several scenarios with a `tests := []struct{...}` slice and `t.Run(tc.name, ...)`.
3. **Name cases as sentences** that explain a failure without opening the file: `"unknown user ID returns error"`, not `"test2"`.
4. **Given / When / Then**: mark the three phases in every case with comments.
   - **Given**: set up preconditions, inputs and mocks
   - **When**: call the code under test once
   - **Then**: assert the outcome
5. **Cover failure paths**, not just the happy path: errors, empty input, boundaries, context cancellation.
6. Assert with clear messages (`assert.Equal`, `assert.Error` from testify are fine). Avoid hand-written `if x != y { t.Errorf(...) }` chains.
7. For bug fixes, add a case that fails without the fix.
8. For new features and business rules, write the tests **before** the code. Follow the `kostlabs-go-tdd` workflow.

## Template

```go
func TestGetUserByID(t *testing.T) {
    tests := []struct {
        name     string
        given    int
        wantUser *User
        wantErr  bool
    }{
        {
            name:     "valid user ID returns user",
            given:    1,
            wantUser: &User{ID: 1, Name: "Alice"},
        },
        {
            name:    "unknown user ID returns error",
            given:   999,
            wantErr: true,
        },
    }

    for _, tc := range tests {
        t.Run(tc.name, func(t *testing.T) {
            // Given
            repo := newMockUserRepository()

            // When
            user, err := repo.GetUserByID(tc.given)

            // Then
            if tc.wantErr {
                assert.Error(t, err)
                return
            }

            assert.NoError(t, err)
            assert.Equal(t, tc.wantUser, user)
        })
    }
}
```

## Anti-pattern

```go
func TestGetUser(t *testing.T) {
    repo := newMockUserRepository()
    user, err := repo.GetUserByID(1)
    if err != nil {
        t.Fatal(err)
    }
    if user.ID != 1 {
        t.Errorf("expected ID 1, got %d", user.ID)
    }
}
```

This test has no structure, covers only the happy path and gives an unclear failure message.

## Before you finish

- [ ] `go test ./...` passes (add `-race` when concurrency is involved)
- [ ] Every new or changed behaviour has a success case and a failure case
- [ ] Case names read as specifications
- [ ] Given / When / Then comments are present
