@echo off
setlocal EnableExtensions DisableDelayedExpansion
rem Run from PowerShell or Command Prompt: cmd /c .\UPLOAD_TO_GITHUB.cmd
rem Uses the installed Git credential manager. No tokens belong in this file.
set "UPLOAD_REPO_URL=https://github.com/alamalraawi-web/student-auth-mvc.git"
pushd "%~dp0"
if errorlevel 1 exit /b 1

echo Student authentication MVC - GitHub upload (helper 3)
echo Target: %UPLOAD_REPO_URL%
echo Sign in as alamalraawi-web if Git opens a browser.
echo.

if not exist "pubspec.yaml" goto missing_project
if not exist "lib\main.dart" goto missing_project
git --version >nul 2>&1
if errorlevel 1 goto missing_git

if exist ".git" goto repository_ready
git init --initial-branch=main
if errorlevel 1 goto failed

:repository_ready
rem Read Git's current branch directly, without line-matching filters.
set "UPLOAD_CURRENT_BRANCH="
for /f "delims=" %%B in ('git symbolic-ref --quiet --short HEAD 2^>nul') do set "UPLOAD_CURRENT_BRANCH=%%B"
if not defined UPLOAD_CURRENT_BRANCH goto wrong_branch
if "%UPLOAD_CURRENT_BRANCH%"=="main" goto branch_ready
rem Only rename a newly initialized repository with no commits yet.
rem Existing repositories with commits on another branch are left untouched.
git rev-parse --quiet --verify HEAD >nul 2>&1
if not errorlevel 1 goto wrong_branch
powershell.exe -NoLogo -NoProfile -NonInteractive -Command "$ErrorActionPreference = 'Stop'; try { $localRefs = @(& git for-each-ref refs/heads); if ($LASTEXITCODE -ne 0 -or $localRefs.Count -gt 0) { exit 1 }; exit 0 } catch { exit 1 }"
if errorlevel 1 goto wrong_branch
echo New repository without commits: changing the initial branch to main...
git symbolic-ref HEAD refs/heads/main
if errorlevel 1 goto failed
:branch_ready
git rev-parse --quiet --verify MERGE_HEAD >nul 2>&1
if not errorlevel 1 goto unfinished_operation
git rev-parse --quiet --verify CHERRY_PICK_HEAD >nul 2>&1
if not errorlevel 1 goto unfinished_operation
git rev-parse --quiet --verify REVERT_HEAD >nul 2>&1
if not errorlevel 1 goto unfinished_operation
if exist ".git\rebase-merge" goto unfinished_operation
if exist ".git\rebase-apply" goto unfinished_operation

git remote get-url origin >nul 2>&1
if errorlevel 1 goto add_origin
goto check_origin

:add_origin
git remote add origin "%UPLOAD_REPO_URL%"
if errorlevel 1 goto failed

:check_origin
rem Compare every effective fetch/push URL. Git errors and empty output are failures.
rem PowerShell reads each URL as data; no FINDSTR line matching is used.
powershell.exe -NoLogo -NoProfile -NonInteractive -Command "$ErrorActionPreference = 'Stop'; try { $expected = 'https://github.com/alamalraawi-web/student-auth-mvc.git'; $plain = 'https://github.com/alamalraawi-web/student-auth-mvc'; $fetchUrls = @(& git remote get-url --all origin); if ($LASTEXITCODE -ne 0 -or $fetchUrls.Count -eq 0) { exit 21 }; $pushUrls = @(& git remote get-url --push --all origin); if ($LASTEXITCODE -ne 0 -or $pushUrls.Count -eq 0) { exit 21 }; $comparer = [StringComparer]::OrdinalIgnoreCase; foreach ($url in ($fetchUrls + $pushUrls)) { if (-not ($comparer.Equals([string]$url, $expected) -or $comparer.Equals([string]$url, $plain))) { exit 20 } }; exit 0 } catch { exit 21 }"
set "UPLOAD_ORIGIN_CHECK=%ERRORLEVEL%"
if "%UPLOAD_ORIGIN_CHECK%"=="20" goto wrong_origin
if not "%UPLOAD_ORIGIN_CHECK%"=="0" goto origin_check_failed

echo [1/4] Checking access and downloading the current repository history...
git fetch --prune origin
if errorlevel 1 goto access_failed
set "UPLOAD_REMOTE_MAIN=0"
git show-ref --verify --quiet refs/remotes/origin/main
if not errorlevel 1 goto remote_main_exists
powershell.exe -NoLogo -NoProfile -NonInteractive -Command "$ErrorActionPreference = 'Stop'; try { $remoteRefs = @(& git for-each-ref refs/remotes/origin); if ($LASTEXITCODE -ne 0) { exit 21 }; if ($remoteRefs.Count -gt 0) { exit 20 }; exit 0 } catch { exit 21 }"
set "UPLOAD_REFS_CHECK=%ERRORLEVEL%"
if "%UPLOAD_REFS_CHECK%"=="20" goto remote_other_branch
if not "%UPLOAD_REFS_CHECK%"=="0" goto failed
goto author_name

:remote_main_exists
set "UPLOAD_REMOTE_MAIN=1"

:author_name
git config --get user.name >nul 2>&1
if not errorlevel 1 goto author_email
echo Git needs a commit author name. This is saved for this project only.
powershell.exe -NoProfile -Command "$authorValue = Read-Host 'Commit author name'; if ([string]::IsNullOrWhiteSpace($authorValue)) { exit 1 }; & git config --local user.name $authorValue; exit $LASTEXITCODE"
if errorlevel 1 goto failed

:author_email
git config --get user.email >nul 2>&1
if not errorlevel 1 goto author_ready
echo Enter an email associated with your GitHub account.
echo You may copy your private noreply address from GitHub Settings / Emails.
powershell.exe -NoProfile -Command "$authorValue = Read-Host 'Commit author email'; if ([string]::IsNullOrWhiteSpace($authorValue)) { exit 1 }; & git config --local user.email $authorValue; exit $LASTEXITCODE"
if errorlevel 1 goto failed

:author_ready
git var GIT_AUTHOR_IDENT >nul 2>&1
if errorlevel 1 goto failed
echo [2/4] Saving project files in a local commit...
git add --all -- .
if errorlevel 1 goto failed
git diff --cached --quiet
if errorlevel 2 goto failed
if errorlevel 1 goto make_commit
goto merge_remote

:make_commit
git commit -m "Complete student authentication MVC assignment"
if errorlevel 1 goto failed

:merge_remote
echo [3/4] Combining existing remote history when present...
if "%UPLOAD_REMOTE_MAIN%"=="0" goto push_project
git merge --allow-unrelated-histories --no-edit refs/remotes/origin/main
if errorlevel 1 goto merge_failed

:push_project
echo [4/4] Uploading main to GitHub...
git push --set-upstream origin main
if errorlevel 1 goto push_failed
echo.
echo UPLOAD COMPLETE
echo Open: https://github.com/alamalraawi-web/student-auth-mvc
echo Check the Code tab for lib, test, android, ios and web.
popd
endlocal
exit /b 0

:missing_project
echo ERROR: Extract the entire ZIP first. Keep this file beside pubspec.yaml.
goto failed

:missing_git
echo ERROR: Git is not installed or is missing from PATH.
echo Install Git for Windows: https://git-scm.com/download/win
echo Then close and reopen VS Code and run the same command.
goto failed

:wrong_branch
echo ERROR: Git is not on main, or its current branch cannot be determined.
echo An existing branch with commits was not renamed; inspect git status before proceeding.
goto failed

:unfinished_operation
echo ERROR: A previous merge, rebase, cherry-pick or revert is unfinished.
echo Complete that Git operation before running this uploader again.
goto failed

:wrong_origin
echo ERROR: At least one effective fetch or push URL does not match the target.
echo Expected: %UPLOAD_REPO_URL%
echo Run git remote -v to inspect the current addresses.
echo No remote URL was changed.
goto failed

:origin_check_failed
echo ERROR: The fetch and push URLs could not be verified.
echo Check that powershell.exe and git are available, then run git remote -v.
echo Upload stopped before contacting GitHub.
goto failed

:access_failed
echo ERROR: Git could not read the target repository.
echo Complete GitHub sign-in as alamalraawi-web and confirm repository access.
echo Read the Git error above and the troubleshooting section in START-HERE-AR.md.
goto failed

:remote_other_branch
echo ERROR: The remote has branches but no main branch.
echo No remote branch was replaced. Check its default branch before continuing.
goto failed

:merge_failed
echo ERROR: Existing remote changes need a manual merge.
echo Nothing was pushed. Your local commit and the remote history are retained.
echo Run git status and resolve the reported files in VS Code.
echo To cancel this merge, run git merge --abort.
echo After resolving and completing the merge, run this uploader again.
goto failed

:push_failed
echo ERROR: Git did not confirm a successful push.
echo Read the message above. Access rules or new remote commits may need attention.
echo This script never force-pushes or changes repository protection settings.
goto failed

:failed
echo.
echo Upload did not complete. See START-HERE-AR.md for help.
popd
endlocal
exit /b 1
