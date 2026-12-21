---
name: kostlabs-code-review
description: KostLabs code review and delivery process — self-review checklist, reviewing Go changes against KostLabs guidelines, draft PRs, the 4-eye principle and Conventional Commits messages. Use when reviewing a diff or pull request, preparing a PR, writing commit messages, or asked to check code against the KostLabs / practices.kostlabs.org guidelines.
---

# KostLabs Code Review

The product team that ships a change is responsible for it until it reaches production. Source: https://practices.kostlabs.org

## Reviewing a change

1. Read the whole diff and the code around it before you comment.
2. Check the Go code against the companion skills, when they are installed:
   - `kostlabs-go-style`: naming, layout, formatting, errors, enums, defer, named returns
   - `kostlabs-go-design`: consumer-side and small interfaces, `any`, shadowing, `else`, generics, embedding, SOLID
   - `kostlabs-go-observability`: golog, error-type prefixes, middleware body policy, `ctx` first, 499 and 504 mapping
   - `kostlabs-go-testing`: table-driven Given / When / Then, failure paths covered
   - `kostlabs-go-tdd`: every business rule in the requirement has a test case, and only boundaries are mocked
3. Run what you can: `gofmt -l .`, `go vet ./...`, `go test ./...` and golangci-lint if the project has it.
4. Report findings ranked by severity: **correctness and security**, then **guideline violations**, then **nits**. Cite `file:line`, quote the rule and suggest the fix.
5. Don't approve a change that you or the author have not verified in action, through local tests, a demo or a test environment.

## Panel review

For a full review, use the `kostlabs-code-review-panel` skill from [KostLabs/code-review-skillset](https://github.com/KostLabs/code-review-skillset). It runs four reviewer agents in parallel (Software Solutions Architect, SRE, QA Engineer, Cybersecurity Pentester) and merges their findings into one review.

## Self-review checklist (author, before you request review)

```
- [ ] My code follows the style guidelines of this project
- [ ] I have performed a self-review of my code
- [ ] I have commented my code, particularly in hard-to-understand areas
- [ ] I have made corresponding changes to the documentation
- [ ] My changes generate no new warnings
- [ ] I've performed/added tests/lints that prove my fix is effective or that my feature works
```

Put this checklist in the PR description.

## Process

- **Draft PR first.** Open the PR as a draft, check it against the guidelines, and only then mark it ready and assign reviewers.
- **4-eye principle.** Every change needs approval from **two** team members before it merges into the main branch. If only one person is available, one senior or mentor approval is enough. Reviewers test the change locally, or ask the author for a demo or test environment.
- Never merge your own PR without the required approvals.

## Commit messages

Use [Conventional Commits](https://www.conventionalcommits.org/en/v1.0.0/) unless the project has its own convention. Write a type, an optional scope, and an imperative lowercase summary:

```
feat: add user registration endpoint
fix(auth): reject expired refresh tokens
refactor(repository): move UserRepository interface to service
```

Bad: `Added new feature`, `fix stuff`, `WIP`.
