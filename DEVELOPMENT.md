# Automated Emulator Manifest System

## Overview

This system automates the creation of emulator manifests for the Scoop Emulators bucket. It eliminates manual configuration by:

- Automatically detecting emulator platforms (N64, PS2, GameCube, etc.)
- Creating complete JSON manifests with proper configurations
- Setting up portable mode for local game storage
- Migrating data from AppData/Documents automatically
- Handling version updates and autoupdate configurations

## Quick Start

### For Users: Request an Emulator

1. Go to [GitHub Issues](https://github.com/borger/scoop-emulators/issues)
2. Open an **Emulator Request** issue, including the project's repository URL

A maintainer reviews the request and labels it. The handler then builds the
manifest and reports back on the issue.

### For Developers: Create a Manifest

```powershell
.\bin\create-manifest.ps1 -RepoUrl "https://github.com/gopher64/gopher64"
```

That's it! The script will:

- Download the latest release
- Test the application
- Detect the platform
- Generate a complete manifest

## Features

✅ **Automatic Platform Detection**

- Recognizes 20+ emulator types
- Generates platform-specific shortcuts

✅ **Portable Mode Support**

- Creates portable.txt on install
- Stores game data with the application

✅ **Data Migration**

- Migrates from AppData/Documents
- Centralizes data in portable_data directory

✅ **Version Management**

- Automatic version checking via GitHub
- Autoupdate with hash calculation

✅ **Runtime Monitoring**

- Detects files created during execution
- Automatically includes in persist configuration

✅ **GitHub Integration**

- Process manifest requests via issues
- Updates issues with results

## Files Included

### Scripts

- **`bin/create-manifest.ps1`** - Builds a manifest from a repository or an issue
- **`bin/handle-issue.ps1`** - Detects manifest requests on issues and routes them

### Documentation

- **`README.md`** - Bucket overview and install instructions
- **`CONTRIBUTING.md`** - How to contribute a manifest
- **`DEVELOPMENT.md`** - This file: script reference and workflows
- **`.agents/AGENTS.md`** - PowerShell rules, file standards, manifest patterns
- **`INSTALL_SCOOP.md`** - Setting up Scoop itself

## Usage Examples

### Create from GitHub URL

```powershell
.\bin\create-manifest.ps1 -RepoUrl "https://github.com/gopher64/gopher64"
```

### Create from GitHub Issue

```powershell
.\bin\create-manifest.ps1 -IssueNumber 42 -GitHubToken "ghp_token"
```

### Skip Confirmation Prompts

```powershell
.\bin\create-manifest.ps1 -RepoUrl "..." -NonInteractive
```

## What Gets Created

A complete manifest with:

- ✅ Version information
- ✅ Platform-specific description
- ✅ License information
- ✅ Windows executable/archive
- ✅ SHA256 hash
- ✅ Post-install portable mode setup
- ✅ Pre-install data migration
- ✅ Platform-specific shortcuts
- ✅ Automatic version checking
- ✅ Autoupdate configuration

## GitHub Actions Integration

This is how `.github/workflows/emulator-request.yml` wires it up:

```yaml
name: Handle Emulator Request

on:
  issues:
    types: [labeled]

jobs:
  process-request:
    if: contains(fromJSON('["request-emulator", "add-app", "package-request"]'), github.event.label.name)
    runs-on: windows-latest
    permissions:
      contents: write
      pull-requests: write
      issues: write
    steps:
      - uses: actions/checkout@v7

      - name: Generate Manifest
        shell: pwsh
        env:
          GITHUB_TOKEN: ${{ secrets.GITHUB_TOKEN }}
        run: |
          .\bin\create-manifest.ps1 -IssueNumber ${{ github.event.issue.number }} -GitHubToken $env:GITHUB_TOKEN -CreatePR -NonInteractive
```

The handler runs on `labeled` only, and the label is applied by hand. It
downloads, launches and installs the project named in the issue body, so that
work begins once a maintainer has read the request.

## Supported Emulator Platforms

The system auto-detects:

## Nintendo

- N64 (gopher64, mupen64)
- GameCube/Wii (dolphin)
- Wii U (cemu)
- Switch (yuzu, ryujinx)
- 3DS (citra)
- DS (melonds)
- Game Boy (sameboy, visualboyadvance)
- Super Nintendo (snes9x, bsnes)

## Sony

- PlayStation 1 (duckstation, pcsx)
- PlayStation 2 (pcsx2)
- PlayStation 3 (rpcs3)
- PlayStation Portable (ppsspp)

## Other

- Sega Genesis, Dreamcast (flycast, redream)
- Microsoft Xbox, Xbox 360 (xenia)
- Arcade (MAME)
- Multi-system (RetroArch)

## Next Steps

1. **Read the Docs**
    - Start with [README.md](README.md)
    - Contributing a manifest: [CONTRIBUTING.md](CONTRIBUTING.md)

2. **Set Up GitHub Actions** (optional)
    - Automatically process issues
    - Enable manifest requests

3. **Start Creating Manifests**
    - Request via issues
    - Or run script directly

4. **Validate and Deploy**
    - Run validation tests
    - Commit to main
    - Automatic merge on success

## Documentation

- 📖 [README.md](README.md) - Bucket overview and install instructions
- 📘 [CONTRIBUTING.md](CONTRIBUTING.md) - How to contribute a manifest
- 🔧 [.agents/AGENTS.md](.agents/AGENTS.md) - PowerShell rules and manifest patterns
- 🗺️ [INSTALL_SCOOP.md](INSTALL_SCOOP.md) - Setting up Scoop itself

## System Benefits

✨ **Time Saving**

- Manifest creation in 5-10 minutes
- Automatic testing and validation

📦 **Consistency**

- All manifests follow same structure
- Standard configurations across bucket

🎮 **User-Friendly**

- Portable mode by default
- Automatic data migration
- Clean installation experience

🔄 **Maintainable**

- Automatic version updates
- Hash auto-calculation
- GitHub-based change tracking

🤝 **Community Friendly**

- Users can request emulators via issues
- No need for user technical knowledge
- Transparent automation

## Requirements

- Windows 11 or later
- PowerShell 5.1 or 7.x
- GitHub API access (for GitHub-based features)
- Git (for committing manifests)

## Support

For help:

1. Check [README.md](README.md)
2. Review [CONTRIBUTING.md](CONTRIBUTING.md) before sending a change
3. See the "Getting Help" section below for per-script help
4. Open an issue on GitHub

## Status

✅ **Production Ready**

- Fully implemented and tested
- Comprehensive documentation provided
- Ready for immediate use
- Integration with GitHub Actions ready

## License

GPLv2 (same as bucket)

---

**Ready to add emulators?** Start with [CONTRIBUTING.md](CONTRIBUTING.md) 👈

## PowerShell Scripts Reference

Quick reference for all PowerShell scripts in the `bin/` directory.

## JSON Formatting

Pre-commit formats JSON manifests with the PowerShell `formatjson.ps1` wrapper, which uses Scoop's canonical formatter. Run it manually for all manifests with:

```powershell
pre-commit run formatjson --all-files
```

## Manifest Creation & Automation

### create-manifest.ps1

**Purpose**: Automatically create complete emulator manifests from GitHub repositories.

**Usage**:

```powershell
# Create from GitHub URL
.\bin\create-manifest.ps1 -RepoUrl "https://github.com/owner/repo"

# Create from GitHub issue
.\bin\create-manifest.ps1 -IssueNumber 123 -GitHubToken "ghp_..."

# Skip confirmations
.\bin\create-manifest.ps1 -RepoUrl "..." -NonInteractive
```

**Features**:

- Auto-detects platform (Nintendo, PlayStation, etc.)
- Monitors runtime for created files
- Generates portable mode setup
- Creates data migration script
- Updates GitHub issues

**Time**: 2-5 minutes per manifest

---

### handle-issue.ps1

**Purpose**: Process GitHub issues for manifest creation or bugfixes.

**Usage**:

```powershell
# Process specific issue
.\bin\handle-issue.ps1 -IssueNumber 123 -GitHubToken "token"

# Detect and process request issues
.\bin\handle-issue.ps1 -GitHubToken "token"
```

**Features**:

- Detects manifest requests automatically
- Routes to create-manifest.ps1
- Fixes broken manifests
- Posts results to issues
- Handles Copilot assistance

---

## Validation Scripts

### checkver.ps1

**Purpose**: Test version detection configuration.

**Usage**:

```powershell
# Check specific manifest
.\bin\checkver.ps1 -App gopher64 -Dir bucket

# Check all manifests
.\bin\checkver.ps1 -Dir bucket
```

**Output**: Latest detected version

**Must Pass**: Before autoupdate works

---

### check-autoupdate.ps1

**Purpose**: Validate autoupdate configuration is correct.

**Usage**:

```powershell
.\bin\check-autoupdate.ps1 -ManifestPath bucket\gopher64.json
```

**Checks**:

- Architecture URLs are valid
- Version placeholder `$version` exists
- Hash placeholder `$sha256` exists

**Must Pass**: Before using autoupdate

---

### check-manifest-install.ps1

**Purpose**: Test that manifest actually installs correctly.

**Usage**:

```powershell
.\bin\check-manifest-install.ps1 -ManifestPath bucket\gopher64.json
```

**Steps**:

1. Downloads executable
2. Verifies hash
3. Installs app
4. Runs post-install scripts
5. Uninstalls and cleans up

**Must Pass**: Before committing manifest

---

### checkurls.ps1

**Purpose**: Verify all download URLs are accessible.

**Usage**:

```powershell
.\bin\checkurls.ps1 -App gopher64 -Dir bucket
```

**Detects**: 404 errors, broken links, redirects

**Recommended**: Before committing

---

### checkhashes.ps1

**Purpose**: Verify SHA256 hashes match actual files.

**Usage**:

```powershell
.\bin\checkhashes.ps1 -App gopher64 -Dir bucket
```

**Detects**: Hash mismatches, corrupted downloads

**Recommended**: Before committing

---

## Manifest Management

### update-manifest.ps1

**Purpose**: Update version and hashes from latest release.

**Usage**:

```powershell
# Preview changes (dry-run)
.\bin\update-manifest.ps1 -ManifestPath bucket\gopher64.json

# Apply updates
.\bin\update-manifest.ps1 -ManifestPath bucket\gopher64.json -Update

# Apply without confirmation
.\bin\update-manifest.ps1 -ManifestPath bucket\gopher64.json -Update -Force
```

**Updates**:

- Latest version number
- Download URLs
- SHA256 hashes

**Note**: For simple version bumps, don't use update-manifest.ps1

---

### autofix-manifest.ps1

**Purpose**: Automatically repair broken or outdated manifests.

**Usage**:

```powershell
# Auto-fix broken manifest
.\bin\autofix-manifest.ps1 -ManifestPath bucket\gopher64.json

# With GitHub integration
.\bin\autofix-manifest.ps1 -ManifestPath bucket\gopher64.json `
  -GitHubToken "token" -NotifyOnIssues
```

**Repairs**:

- Version format mismatches
- Broken URLs
- Missing hashes
- Outdated checkver config
- Retries empty or transient upstream checkver responses before escalating

**Success Rate**: ~95% for common issues

---

## Utility Scripts

### formatjson.ps1

**Purpose**: Format and validate JSON structure using Scoop's canonical formatter.

**Usage**:

```powershell
# Format all manifests
.\bin\formatjson.ps1

# Format specific bucket
.\bin\formatjson.ps1 -Dir .\bucket
```

**Ensures**:

- Proper indentation
- Valid JSON structure
- Consistent formatting

**Note**: Keeping Scoop's canonical formatting ensures manifests pass the Scoop GitHub Actions lint check.

---

### missing-checkver.ps1

**Purpose**: Find manifests without version detection.

**Usage**:

```powershell
.\bin\missing-checkver.ps1 -Dir bucket
```

**Output**: List of manifests needing checkver configuration

**Action**: Add checkver to identified manifests

---

### validate-and-merge.ps1

**Purpose**: Run all validation tests and auto-merge on success.

**Usage**:

```powershell
.\bin\validate-and-merge.ps1 -ManifestPath bucket\gopher64.json `
  -PullRequestNumber 123 -GitHubToken "token" -GitHubRepo "owner/repo"
```

**Steps**:

1. Runs checkver, check-autoupdate, check-manifest-install
2. Posts results to PR
3. Auto-merges if all pass
4. Requests Copilot fixes if failed

**Used By**: GitHub Actions

---

### auto-pr.ps1

**Purpose**: Create pull requests for manifest updates.

**Usage**:

```powershell
# Create PRs to default upstream
.\bin\auto-pr.ps1

# Create PRs to custom upstream
.\bin\auto-pr.ps1 -upstream "username/fork:develop"
```

**Upstream Default**: borger/scoop-emulators:main

**Used By**: Automated update workflows

---

### test.ps1

**Purpose**: Run all Pester tests for the bucket.

**Usage**:

```powershell
.\bin\test.ps1
```

**Requirements**:

- Pester 6.2.0+
- BuildHelpers 2.0.1+

**Output**: Test results summary

---

## Typical Workflows

### ✅ Creating a New Manifest

```powershell
# 1. Create manifest
.\bin\create-manifest.ps1 -RepoUrl "https://github.com/..."

# 2. Run all validation tests (must all pass)
.\bin\checkver.ps1 -Dir bucket -App appname
.\bin\check-autoupdate.ps1 -ManifestPath bucket\appname.json
.\bin\check-manifest-install.ps1 -ManifestPath bucket\appname.json

# 3. Commit
git add bucket\appname.json
git commit -m "feat(appname): add manifest"
git push
```

### ✅ Updating an Existing Manifest

```powershell
# 1. Update to latest version
.\bin\update-manifest.ps1 -ManifestPath bucket\appname.json -Update

# 2. Validate
.\bin\checkver.ps1 -Dir bucket -App appname
.\bin\check-manifest-install.ps1 -ManifestPath bucket\appname.json

# 3. Commit
git add bucket\appname.json
git commit -m "chore(appname): update to latest version"
git push
```

### ✅ Fixing a Broken Manifest

```powershell
# 1. Auto-fix
.\bin\autofix-manifest.ps1 -ManifestPath bucket\appname.json

# 2. Validate
.\bin\check-manifest-install.ps1 -ManifestPath bucket\appname.json

# 3. Commit
git add bucket\appname.json
git commit -m "fix(appname): repair manifest"
git push
```

### ✅ Processing GitHub Issues

```powershell
# 1. When someone files a manifest request issue:
.\bin\handle-issue.ps1 -IssueNumber 123 -GitHubToken "token"

# 2. System automatically:
# - Creates manifest
# - Updates issue with results
# - Adds success labels
```

---

## Getting Help

All scripts have built-in help:

```powershell
# View synopsis
Get-Help .\bin\checkver.ps1

# View full help
Get-Help .\bin\checkver.ps1 -Full

# View examples
Get-Help .\bin\checkver.ps1 -Examples
```

---

## Exit Codes

Scripts use these exit codes:

- **0** - Success
- **1** - General error
- **-1** - Validation failed

---

## Environment Variables

**SCOOP_HOME** - Path to Scoop installation (auto-detected if not set)

**GITHUB_TOKEN** - GitHub API token (used by handle-issue.ps1, validate-and-merge.ps1)

**GITHUB_REPOSITORY** - Repository in format "owner/repo" (for GitHub Actions)

---

## Quick Tips

1. **Before committing**, run: `.\bin\check-manifest-install.ps1`
2. **For format issues**, run: `.\bin\formatjson.ps1`
3. **For version updates**, run: `.\bin\update-manifest.ps1 -Update`
4. **For broken manifests**, run: `.\bin\autofix-manifest.ps1`
5. **For new requests**, the system processes automatically

---

For detailed documentation, see:

- README.md - Bucket overview and install instructions
- CONTRIBUTING.md - How to contribute a manifest
- .agents/AGENTS.md - PowerShell rules and manifest patterns
