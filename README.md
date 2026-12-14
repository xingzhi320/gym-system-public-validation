# Gym System Public Validation

Public continuous-validation workflows for the offline desktop packages of 卓越体能智能管理系统.

## Scope

- This repository contains CI workflow definitions only.
- It does not contain application Java/Vue/TypeScript source code, databases, user accounts, member tokens, JWT secrets or other credentials.
- Build inputs are downloaded from public CDN URLs and verified with fixed SHA-256 hashes and exact byte counts.
- The macOS input contains compiled backend/frontend production artifacts and a precompiled launcher JAR, not application source code.
- Runtime downloads occur only on the build runner. Installed target machines do not need Java, Node.js, npm, Maven or network downloads.

## Visibility

Workflow logs, validation reports, prerelease tags and generated installation artifacts in this repository are public. Do not commit private source code, production data, credentials or tokens.

## Validation boundaries

- Windows Server results supplement, but do not replace, native Windows 10/11 desktop validation.
- macOS Intel validation uses an Intel runner and does not substitute Rosetta emulation for native execution.
- Generated packages are prerelease validation artifacts unless explicitly promoted to a formal release.
- Commercial Windows code signing and Apple Developer ID signing/notarization are separate release requirements.
