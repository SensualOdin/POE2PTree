@echo off
cd /d "c:\Users\ggewi\OneDrive\Desktop\poe2ptree\POE2PTree-dev"

echo Checking git status...
git status 2>&1

echo.
echo Initializing git if needed...
if not exist ".git" (
    git init
    git remote add origin https://github.com/SensualOdin/POE2PTree.git
)

echo.
echo Current remotes:
git remote -v

echo.
echo Adding all files...
git add -A

echo.
echo Committing...
git commit -m "Add AI leveling order display and fix level setting"

echo.
echo Pushing to origin dev...
git push -u origin dev

echo.
echo Done!
pause
