# Completion rules regression tests

Run locally with Node 22 and Java 17 or later:

```
cd test/firestore
npm install
npm test
```

These tests use the local Firestore emulator and the demo project ID
`demo-dalil-test`. They do not access the live Firebase project.
The emulator uses port 8085. The first run downloads the emulator.

The 75 checks cover exact-listing completion, atomic rollback, idempotency,
legacy partial-completion repair, notifications in the transaction, requests
without offered listings, roles, immutable request fields, and denial of
forged accepted requests or unrelated listing changes. Rating tests verify
bounded stars, per-side uniqueness, exact aggregate arithmetic and atomic flags.
Write audit tests exercise profile/token updates, favorites, listing CRUD,
request lifecycle/notifications and direct/request chat creation and messages.
