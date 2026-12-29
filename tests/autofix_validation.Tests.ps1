Describe 'Auto-fix validation helpers' {
    BeforeAll {
        . "$PSScriptRoot\TestHelpers.ps1"
        $scriptPath = Join-Path $PSScriptRoot '..\bin\autofix-manifest.ps1'
        $libraryPath = Join-Path $PSScriptRoot '..\bin\lib-releasehelpers.ps1'
        . (Get-TestFunctionScriptBlock -Path $libraryPath -Name 'Invoke-PowerShellScript')
        foreach ($functionBlock in (Get-TestFunctionScriptBlock -Path $scriptPath -Name @(
                    'Invoke-ManifestInstallCheck',
                    'Publish-AutoFixFailureIssue',
                    'Add-Issue',
                    'Test-FixIntegrity',
                    'Get-IssueMarker',
                    'Get-GitHubApiHeaders',
                    'Get-OpenAutoFixIssues',
                    'Test-TransientAutoFixFailure',
                    'New-GitHubIssue',
                    'Get-RepositoryInfo',
                    'Get-ReleaseAssetForArchitecture',
                    'Get-GitHubReleaseVersion',
                    'Get-VersionFromReleaseValue',
                    'Test-ManifestDownloadAccessibility',
                    'Test-CheckverOutputRetryable',
                    'Invoke-CheckverWithRetries',
                    'Test-VersionLooksValid',
                    'Test-VersionIsOlder'
                ))) {
            . $functionBlock
        }
    }

    It 'validates the manifest with retries disabled' {
        $script:installCall = $null
        Mock Invoke-PowerShellScript {
            $script:installCall = @{
                Path = $Path
                Arguments = @($ArgumentList)
            }
            [pscustomobject]@{ ExitCode = 0; Output = 'Installation successful' }
        }

        $result = Invoke-ManifestInstallCheck `
            -InstallScriptPath 'C:\bucket\bin\check-manifest-install.ps1' `
            -ManifestPath 'C:\bucket\bucket\sample.json' `
            -AppName 'sample'

        $result.ExitCode | Should -Be 0
        $script:installCall.Path | Should -Be 'C:\bucket\bin\check-manifest-install.ps1'
        $script:installCall.Arguments | Should -Contain '-AutoRetry'
        $script:installCall.Arguments | Should -Contain 'False'
        Should -Invoke Invoke-PowerShellScript -Times 1 -Exactly
    }

    It 'retries checkver when an upstream response is empty or transient' {
        $script:checkverAttempts = 0
        Mock Invoke-PowerShellScript {
            $script:checkverAttempts++
            if ($script:checkverAttempts -eq 1) {
                [pscustomobject]@{ ExitCode = 0; Output = '' }
            } else {
                [pscustomobject]@{ ExitCode = 0; Output = 'sample: 1.2.3' }
            }
        }
        Mock Start-Sleep {}

        $result = Invoke-CheckverWithRetries `
            -ScriptPath 'C:\bucket\bin\checkver.ps1' `
            -AppName 'sample' `
            -BucketPath 'C:\bucket\bucket'

        $result | Should -Be 'sample: 1.2.3'
        $script:checkverAttempts | Should -Be 2
        Should -Invoke Start-Sleep -Times 1 -Exactly
    }

    It 'retries HTTP 403 responses but not permanent checkver errors' {
        Test-CheckverOutputRetryable -Output 'The remote server returned an error: (403) Forbidden.' | Should -BeTrue
        Test-CheckverOutputRetryable -Output "sample: couldn't match regex" | Should -BeFalse
    }

    It 'does not treat a server that rejects HEAD as an unreachable download' {
        Mock Invoke-WebRequest {
            if ($Method -eq 'Head') {
                $exception = [System.Exception]::new('Method Not Allowed')
                $exception | Add-Member -MemberType NoteProperty -Name Response -Value ([pscustomobject]@{ StatusCode = 405 })
                throw $exception
            }

            $exception = [System.Exception]::new('Found')
            $exception | Add-Member -MemberType NoteProperty -Name Response -Value ([pscustomobject]@{ StatusCode = 302 })
            throw $exception
        }
        $manifest = [pscustomobject]@{
            architecture = [pscustomobject]@{
                '64bit' = [pscustomobject]@{ url = 'https://example.test/download' }
            }
        }

        $result = Test-ManifestDownloadAccessibility -Manifest $manifest

        $result.Success | Should -BeTrue
        $result.Failures | Should -BeNullOrEmpty
        Should -Invoke Invoke-WebRequest -Times 1 -Exactly -ParameterFilter {
            $Method -eq 'Get' -and
            $MaximumRedirection -eq 0 -and
            $Headers.Range -eq 'bytes=0-0'
        }
    }

    It 'still detects a missing download when the HEAD fallback returns 404' {
        Mock Invoke-WebRequest {
            $statusCode = if ($Method -eq 'Head') { 405 } else { 404 }
            $exception = [System.Exception]::new("HTTP $statusCode")
            $exception | Add-Member -MemberType NoteProperty -Name Response -Value ([pscustomobject]@{ StatusCode = $statusCode })
            throw $exception
        }
        $manifest = [pscustomobject]@{
            architecture = [pscustomobject]@{
                '64bit' = [pscustomobject]@{ url = 'https://example.test/missing' }
            }
        }

        $result = Test-ManifestDownloadAccessibility -Manifest $manifest

        $result.Success | Should -BeFalse
        $result.Failures.Count | Should -Be 1
    }

    It 'creates a tracking issue for an autofix validation failure' {
        $script:issues = @()
        $script:AutoCreateIssues = $true
        $script:NotifyOnIssues = $false
        $script:IssueLog = ''
        $script:GitHubRepo = 'owner/repo'
        $script:GitHubToken = 'test-token'

        Mock New-GitHubIssue { return 42 }

        Publish-AutoFixFailureIssue `
            -Title 'Auto-fix failed for sample - Copilot review needed' `
            -Description 'The install validation failed.'

        Should -Invoke New-GitHubIssue -Times 1 -Exactly -ParameterFilter {
            $Title -eq 'Auto-fix failed for sample - Copilot review needed' -and
            $IssueType -eq 'manifest-error' -and
            $TagCopilot
        }
    }

    It 'suppresses issue creation for transient upstream failures' {
        $script:appName = 'sample'
        Mock Get-OpenAutoFixIssues { throw 'Should not check for existing issues' }
        Mock Invoke-RestMethod { throw 'Should not call the GitHub API' }

        $transientErrors = @(
            'Could not calculate a SHA256 hash: AppVeyor artifact download limit exceeded.',
            'The remote server returned an error: (503) Service Unavailable.',
            "Could not extract version from checkver output for dolphin.`nCheckver output:`ndolphin: The remote server returned an error: (503) Service Unavailable.",
            'The request timed out while accessing the release server.'
        )
        foreach ($description in $transientErrors) {
            $result = New-GitHubIssue `
                -Title 'Auto-fix failed for sample - Copilot review needed' `
                -Description $description `
                -Repository 'owner/repo' `
                -Token 'test-token' `
                -IssueType 'manifest-error' `
                -TagCopilot

            $result | Should -BeTrue
        }
        Should -Invoke Get-OpenAutoFixIssues -Times 0 -Exactly
        Should -Invoke Invoke-RestMethod -Times 0 -Exactly
    }

    It 'uses a supported label when creating the tracking issue' {
        $script:appName = 'sample'
        $script:issues = @()
        $script:createdPayload = $null
        Mock Get-OpenAutoFixIssues { return @() }
        Mock Get-IssueMarker { return '<!-- autofix-app: sample -->' }
        Mock Invoke-RestMethod {
            $script:createdPayload = $Body | ConvertFrom-Json
            [pscustomobject]@{ number = 42 }
        }

        $result = New-GitHubIssue `
            -Title 'Auto-fix failed for sample' `
            -Description 'Install validation failed.' `
            -Repository 'owner/repo' `
            -Token 'test-token' `
            -IssueType 'manifest-error' `
            -TagCopilot

        $result | Should -Be 42
        ($script:createdPayload.labels -join ',') | Should -Be 'bug'
    }

    It 'infers a GitHub repository for shorthand checkver manifests' {
        $manifest = [pscustomobject]@{
            checkver = 'github'
            homepage = 'https://github.com/xtamqispeak/KirbyRecomp'
        }

        $repository = Get-RepositoryInfo -Manifest $manifest

        $repository.Platform | Should -Be 'github'
        $repository.Path | Should -Be 'xtamqispeak/KirbyRecomp'
    }

    It 'selects renamed Windows x64 release assets' {
        $marioAsset = Get-ReleaseAssetForArchitecture -Assets @(
            [pscustomobject]@{ name = 'SuperMarioBrosRecomp-linux-x64.zip'; size = 1 }
            [pscustomobject]@{ name = 'SuperMarioBrosRecomp-windows-x64.zip'; size = 1 }
        ) -Architecture '64bit'
        $wonderAsset = Get-ReleaseAssetForArchitecture -Assets @(
            [pscustomobject]@{ name = 'SuperWonders-v0.4.0-Windows-x64.zip'; size = 1 }
            [pscustomobject]@{ name = 'SuperWonders-v0.4.0-Linux-x64.zip'; size = 1 }
        ) -Architecture '64bit'

        $marioAsset.name | Should -Be 'SuperMarioBrosRecomp-windows-x64.zip'
        $wonderAsset.name | Should -Be 'SuperWonders-v0.4.0-Windows-x64.zip'
    }

    It 'finds prerelease versions when GitHub has no latest stable release' {
        $script:releasesUrl = $null
        Mock Invoke-RestMethod {
            $script:releasesUrl = $Uri
            @(
                [pscustomobject]@{ draft = $true; tag_name = 'v9.9-alpha.9'; name = 'Draft release' }
                [pscustomobject]@{ draft = $false; tag_name = 'v0.5.3-alpha.5'; name = 'Savage Wind 0.5.3' }
                [pscustomobject]@{ draft = $false; tag_name = 'v0.5.2-alpha.5'; name = 'Savage Wind 0.5.2' }
            )
        }

        $version = Get-GitHubReleaseVersion `
            -Repository 'Revivedx/SavageWindRecomp' `
            -Regex 'v([\d.]+-alpha\.\d+)'

        $version | Should -Be '0.5.3-alpha.5'
        $script:releasesUrl | Should -Be 'https://api.github.com/repos/Revivedx/SavageWindRecomp/releases?per_page=100'
    }

    It 'extracts release versions with the manifest regex instead of trusting arbitrary tags' {
        Get-VersionFromReleaseValue -ReleaseValue 'latest' -Regex 'v([\d.]+)' |
            Should -BeNullOrEmpty
        Get-VersionFromReleaseValue -ReleaseValue 'zakantine-v4' -Regex 'zakantine-v([\d.]+)' |
            Should -Be '4'
        Get-VersionFromReleaseValue -ReleaseValue 'release-1.2.3' -Regex 'release-(?<version>\d+\.\d+\.\d+)' |
            Should -Be '1.2.3'
        Get-VersionFromReleaseValue -ReleaseValue '7.3b' -Regex '"tag_name"\s*:\s*"(?<version>[a-f0-9]+)"' |
            Should -BeNullOrEmpty
    }

    It 'does not treat an older numeric release as an update' {
        Test-VersionIsOlder -Candidate '0.1.0' -Current '1.0.0' | Should -BeTrue
        Test-VersionIsOlder -Candidate '1.0.1' -Current '1.0.0' | Should -BeFalse
        Test-VersionIsOlder -Candidate '20261216-g2adf2e8' -Current '20261215-gbe6843e' |
            Should -BeFalse
    }

    It 'creates an issue when install-manifest validation fails' {
        $script:issues = @()
        $script:appName = 'sample'
        $script:invokeCount = 0
        Mock Test-Path { return $true }
        Mock Invoke-PowerShellScript {
            $script:invokeCount++
            if ($script:invokeCount -eq 1) {
                [pscustomobject]@{ ExitCode = 0; Output = 'Manifest updated' }
            } else {
                [pscustomobject]@{ ExitCode = 1; Output = 'Install failed' }
            }
        }
        Mock Publish-AutoFixFailureIssue {}

        $result = Test-FixIntegrity `
            -ManifestPath 'C:\bucket\bucket\sample.json' `
            -AppName 'sample' `
            -ScriptDirectory 'C:\bucket\bin'

        $result | Should -BeFalse
        Should -Invoke Invoke-PowerShellScript -Times 2 -Exactly
        Should -Invoke Publish-AutoFixFailureIssue -Times 1 -Exactly -ParameterFilter {
            $Title -eq 'Auto-fix failed for sample - Copilot review needed' -and
            $Description -match 'check-manifest-install.ps1 failed'
        }
    }
}
