---
name: kostlabs-go-tdd
description: KostLabs test-driven development workflow for Go — describe the business case as Given / When / Then tests with mocked dependencies first, watch them fail, then write the minimum code to pass and refactor. Use when implementing a new feature, business rule, endpoint or service method, or fixing a bug, in Go code in a KostLabs project, and whenever the user asks for TDD or "tests first".
---

# KostLabs Go Test-Driven Development

The business case is written down as tests before any production code. The code is then written to satisfy those tests. Source: https://practices.kostlabs.org

Use this together with `kostlabs-go-testing` (test structure), `kostlabs-go-design` (consumer-side interfaces) and `kostlabs-go-style`.

## Workflow

Follow these steps in order. Don't skip ahead to production code.

### 1. Describe the business case

- Restate the requirement as a short list of scenarios in plain language, covering the success path **and** every rule that rejects or changes the outcome.
- If the requirement is ambiguous or a rule is missing (limits, duplicates, permissions, what happens on failure), **ask the user before writing tests**. Don't invent business rules.
- Each scenario becomes one test case name, written as a sentence: `"already registered email is rejected"`.

### 2. Red: write the tests first

- Write one table-driven test with Given / When / Then comments (see `kostlabs-go-testing`).
- Decide which dependencies the unit needs and declare them as **small interfaces in the consumer package**. Writing the test is how you discover them.
- Mock **only boundaries**: repositories, external APIs, queues, mailers, clocks, random sources. Never mock the unit under test.
- Prefer small hand-written mocks in the `_test.go` file that record calls or return configured values. Use `mockery` or `gomock` only if the project already uses them.
- Assert behaviour: return values, errors (`assert.ErrorIs` against sentinel errors), and calls made on mocks. Don't assert private fields or internal steps.
- Add only the declarations needed to compile (interfaces, error values, constructor, method signature with an empty body that returns zero values).
- **Run the tests and show the failure.** Confirm each case fails on its assertion because the behaviour is missing. A compile error or a broken mock doesn't count as red. Fix the test setup first.

### 3. Green: write the code

- Implement the minimum code that makes the tests pass. Don't add behaviour, options or error cases that no test asks for. If you think one is needed, go back to step 1 and add a scenario.
- Run the tests until they all pass.

### 4. Refactor

- Clean up names, duplication and structure in both code and tests, following `kostlabs-go-style` and `kostlabs-go-design`.
- Run the tests after each change. They must stay green.

### 5. Repeat

Take the next scenario or business rule and start again from step 1 or 2.

## Rules

- **Never change or delete a test to make it pass.** A test changes only when the business case changes. If you believe a test is wrong, stop and ask the user.
- **Bug fixes start with a failing test** that reproduces the bug, then the fix.
- Run `go test ./...` (with `-race` for concurrent code) before you report the work as done, and report the actual result.
- In your summary, list the scenarios you covered, so the user can check them against the business case.

## Example

Business case: *A visitor registers with an email and a password. The password must be at least 8 characters long. An email can only be registered once. After registration the user receives a welcome email.*

Tests first (`service/user_test.go`):

```go
type mockUserRepository struct {
    emailTaken bool
    created    []*model.User
}

func (m *mockUserRepository) ExistsByEmail(ctx context.Context, email string) (bool, error) {
    return m.emailTaken, nil
}

func (m *mockUserRepository) Create(ctx context.Context, user *model.User) error {
    m.created = append(m.created, user)
    return nil
}

type mockMailer struct {
    sent []string
}

func (m *mockMailer) SendWelcome(ctx context.Context, email string) error {
    m.sent = append(m.sent, email)
    return nil
}

func TestUserService_Register(t *testing.T) {
    tests := []struct {
        name        string
        email       string
        password    string
        emailTaken  bool
        wantErr     error
        wantCreated int
        wantMails   int
    }{
        {name: "new user with valid password is created and welcomed", email: "alice@example.com", password: "s3cretpass", wantCreated: 1, wantMails: 1},
        {name: "already registered email is rejected", email: "bob@example.com", password: "s3cretpass", emailTaken: true, wantErr: ErrEmailTaken},
        {name: "password shorter than 8 characters is rejected", email: "carol@example.com", password: "short", wantErr: ErrPasswordTooShort},
    }

    for _, tc := range tests {
        t.Run(tc.name, func(t *testing.T) {
            // Given
            repo := &mockUserRepository{emailTaken: tc.emailTaken}
            mailer := &mockMailer{}
            svc := NewUserService(repo, mailer)

            // When
            err := svc.Register(context.Background(), tc.email, tc.password)

            // Then
            assert.ErrorIs(t, err, tc.wantErr)
            assert.Len(t, repo.created, tc.wantCreated)
            assert.Len(t, mailer.sent, tc.wantMails)
        })
    }
}
```

Code written from the tests (`service/user.go`):

```go
var (
    ErrEmailTaken       = errors.New("email already registered")
    ErrPasswordTooShort = errors.New("password must be at least 8 characters")
)

const minPasswordLength = 8

type UserRepository interface {
    ExistsByEmail(ctx context.Context, email string) (bool, error)
    Create(ctx context.Context, user *model.User) error
}

type Mailer interface {
    SendWelcome(ctx context.Context, email string) error
}

type UserService struct {
    repo   UserRepository
    mailer Mailer
}

func NewUserService(repo UserRepository, mailer Mailer) *UserService {
    return &UserService{repo: repo, mailer: mailer}
}

func (s *UserService) Register(ctx context.Context, email, password string) error {
    if len(password) < minPasswordLength {
        return ErrPasswordTooShort
    }

    taken, err := s.repo.ExistsByEmail(ctx, email)
    if err != nil {
        return fmt.Errorf("checking email availability failed: %w", err)
    }

    if taken {
        return ErrEmailTaken
    }

    // Password hashing and storage omitted for brevity.
    if err := s.repo.Create(ctx, &model.User{Email: email}); err != nil {
        return fmt.Errorf("creating user failed: %w", err)
    }

    if err := s.mailer.SendWelcome(ctx, email); err != nil {
        return fmt.Errorf("sending welcome email failed: %w", err)
    }

    return nil
}
```

## Before you finish

- [ ] Every business rule from the requirement has a named test case, including rejections
- [ ] Tests were written and seen failing before the implementation
- [ ] Only boundaries are mocked, through consumer-side interfaces
- [ ] No test was weakened or removed to get to green
- [ ] `go test ./...` passes and the result is reported
