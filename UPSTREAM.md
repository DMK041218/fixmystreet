# FixMyStreet Upstream Tracking

## Purpose

This document describes how the Malaysian FixMyStreet fork
tracks changes from the official mySociety FixMyStreet project.

The objective is to identify missing security fixes,
bug fixes, and releases while preserving local customizations.

## Repository Information

Group repository:
https://github.com/DMK041218/fixmystreet

Parent repository:
https://github.com/Sinar/fixmystreet

Official upstream:
https://github.com/mysociety/fixmystreet

## Current Maintenance Concerns

The Malaysian fork is based on an older FixMyStreet version.

The parent Sinar repository was archived in June 2024.

The project may be missing security updates, bug fixes,
and improvements from the official upstream.

## Configure Official Upstream

Check existing remotes:

    git remote -v

Add the official upstream:

    git remote add mysociety https://github.com/mysociety/fixmystreet.git

Fetch upstream changes:

    git fetch mysociety

Inspect available upstream branches:

    git branch -r

## Upstream Update Priorities

### Priority 1: Security Fixes

### Identified Security-Related Upstream Changes

The following commits were identified by reviewing
upstream Git history between v2.6 and v6.0.

| Priority | Commit | Description |
|----------|--------|-------------|
| High | f0d7a3babc | Added configuration for CSP headers |
| High | f0dbff290d | Removed use of new window.Function |
| Medium | 01de44c7cf | Removed an additional CSRF check |
| Low | 72e985a90f | Fixed a CSRF-token-related test issue |
| Low | 0a48f7e50d | Updated the Security page |

These changes require further review before being
classified as confirmed security vulnerability fixes.

No upstream changes should be merged automatically.

Review security-related changes since v2.6.

Focus on:

- Authentication and authorization
- Input validation
- Dependency vulnerabilities
- Cross-site scripting prevention
- Cross-site request forgery protection

### Priority 2: Critical Bug Fixes

Review fixes affecting:

- Problem report submissions
- User account management
- Database operations
- Email notifications
- Application stability

### Priority 3: Releases Since v2.6

### Identified Releases After v2.6

The following upstream release tags were identified:

1. v3.0
2. v3.0.1
3. v3.1
4. v3.1.1
5. v4.0
6. v5.0
7. v6.0

These releases require compatibility and security review
before being considered for integration into the
Malaysian FixMyStreet fork.

Review priorities:

1. Security-related fixes
2. Critical application bug fixes
3. Dependency updates
4. Compatibility with Baiki templates
5. Other functional improvements

Review the official upstream release history.

Record the relevant versions and changes.

### Priority 4: Other Improvements

Review:

- Performance improvements
- Accessibility updates
- Developer tooling
- Documentation updates

## Baiki Compatibility

Before applying upstream changes:

1. Identify affected core templates.
2. Compare them against Baiki-specific templates.
3. Review potential conflicts.
4. Preserve Malaysian customizations.
5. Run relevant automated tests.
6. Manually test affected pages.

Do not automatically merge upstream changes.

## Monthly Upstream Review

The repository should perform a monthly upstream check.

The review should identify:

- New upstream releases
- Security fixes
- Important bug fixes
- Potential Baiki compatibility issues

Results should be reviewed before any changes are merged.