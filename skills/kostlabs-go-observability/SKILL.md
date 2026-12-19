---
name: kostlabs-go-observability
description: KostLabs Go logging, REST logger middleware and context.Context propagation rules — golog usage, log format and levels, error-type prefixes (DatabaseError, QueueError…), body-logging policy, passing gin.Context as context.Context, and mapping context errors to 499/504. Use when adding or changing logging, HTTP handlers or middleware, Gin controllers, or any Go function doing I/O in a KostLabs service.
---

# KostLabs Go Observability

Source: https://practices.kostlabs.org

## Logging

- Use **[golog](https://github.com/klabs-hq/golog)**, the KLabs structured logger. Never use stdlib `log`, `fmt.Println` or `log.Print` in production code.
- Use one entry format everywhere: `<timestamp> <service> <action> [fields...]`
  - **timestamp**: RFC 3339, UTC
  - **service**: the emitting service, for example `user-service`
  - **action**: the operation, for example `GetUserByID` or `ProcessPayment`
  - **fields**: structured key/values such as `user_id` and `request_id`
- Every entry has a level:

  | Level | Use for |
  |---|---|
  | DEBUG | diagnostic detail |
  | INFO | normal operation |
  | WARN | something unexpected that the service survived |
  | ERROR | an operation that failed |
  | FATAL | the service cannot continue |

### Error-type prefix

Start every error log message with exactly one type:

| Type | When |
|---|---|
| `DatabaseError` | queries, transactions, timeouts, integrity violations |
| `QueueError` | SQS, RabbitMQ and similar: processing or delivery failures |
| `ValidationError` | input validation failures |
| `ServerError` | unexpected internal failures, panics, logic bugs, deadlines exceeded |
| `ClientError` | bad or incomplete requests from the caller, client cancellations |
| `InternalCommunicationError` | service-to-service or service-to-backend connectivity (network, DNS, DB connection) |

```go
// good
logger.Error("DatabaseError: inserting user failed", "user_id", id, "error", err)

// bad: no type, no context
logger.Error(err)
```

## REST logger middleware

Every REST service has a logger middleware.

**Log on every request:** the method, the URI, the latency (until the response starts), the round-trip time, the `X-Request-ID` header and the status code.

**Log only for 401, 403 and 5xx responses:** request and response bodies with **sensitive fields redacted**, request and response headers, and custom fields such as user ID and tenant ID.

Never log bodies for 2xx or 3xx responses. It costs ingestion money and leaks data.

```go
status := c.Writer.Status()
if status == http.StatusUnauthorized ||
    status == http.StatusForbidden ||
    status >= http.StatusInternalServerError {
    entry = entry.WithField("response_body", redact(blw.body.String()))
}
```

## Context propagation

- Any function that does I/O, calls another service or can be cancelled takes **`ctx context.Context` as its first parameter**.
- Service and repository layers depend only on `context.Context`, never on a framework context type.
- In Gin, **pass `*gin.Context` itself** as the `context.Context`. Don't pass `ginCtx.Request.Context()`, which drops Gin's request lifecycle. Never mix the stdlib context with a framework context.

```go
// controller
func (c *UserController) GetUser(ginCtx *gin.Context) {
    user, err := c.userService.GetUserByID(ginCtx, ginCtx.Param("id"))
    if err != nil {
        handleContextError(ginCtx, err)
        return
    }

    ginCtx.JSON(http.StatusOK, user)
}

// service
func (s *UserService) GetUserByID(ctx context.Context, id string) (*model.User, error) {
    return s.repo.FindByID(ctx, id)
}
```

### Context errors → HTTP status

| Error | Status | Log as |
|---|---|---|
| `context.Canceled` | **499** (client closed the request) | `ClientError` |
| `context.DeadlineExceeded` | **504** Gateway Timeout | `ServerError` |
| anything else | 500 | the matching type |

```go
func handleContextError(c *gin.Context, err error) {
    switch {
    case errors.Is(err, context.Canceled):
        c.JSON(499, gin.H{"error": "request cancelled by client"})

    case errors.Is(err, context.DeadlineExceeded):
        c.JSON(http.StatusGatewayTimeout, gin.H{"error": "request timed out"})

    default:
        c.JSON(http.StatusInternalServerError, gin.H{"error": "internal error"})
    }
}
```

Log the context error with its type *before* you respond. Always use `errors.Is`, never `==`.

## Before you finish

- [ ] golog only, with no `fmt.Println`, `log.Print` or stdlib `log`
- [ ] Every error log has a type prefix and structured fields
- [ ] Bodies are logged only on 401, 403 and 5xx, and redacted
- [ ] `ctx` is the first parameter of every I/O function, and the Gin context is passed as-is
- [ ] `context.Canceled` maps to 499 and `context.DeadlineExceeded` to 504
