# 皇帝婚礼请柬 → GitHub Pages 一键部署脚本
# 用法：PowerShell 里运行 .\deploy.ps1
# 首次需要手动填 GitHub 用户名 + Personal Access Token

# ============================================================
# ↓↓↓ 这里填你的 GitHub 用户名 ↓↓↓
$GITHUB_USER = "你的GitHub用户名"
# ============================================================
# ↑↑↑ 只改这里就行 ↑↑↑

$RepoName    = "wedding-invitation"
$RepoDir     = "c:\Users\ZhuanZ1\Downloads\tuan-main\invitations\wedding-invitation"
$PagesUrl    = "https://$GITHUB_USER.github.io/$RepoName/"

Write-Host "`n=========================================" -ForegroundColor Yellow
Write-Host " 皇帝婚礼请柬 → GitHub Pages 一键部署" -ForegroundColor Yellow
Write-Host "=========================================`n" -ForegroundColor Yellow

Set-Location $RepoDir

# 1) 检查 git 仓库状态
if (-not (Test-Path ".git")) {
    Write-Host "❌ 当前目录没有 git 仓库" -ForegroundColor Red
    exit 1
}
$status = git status --porcelain
if ($status) {
    Write-Host "⚠️  有未提交的改动，先 commit..." -ForegroundColor Yellow
    git add -A
    git commit -m "update"
}
git branch -M main

# 2) 检查 remote
$remote = git remote 2>$null
if ($remote -match "origin") {
    git remote remove origin
}
git remote add origin "https://github.com/$GITHUB_USER/$RepoName.git"

# 3) 推送（会提示输入 GitHub Token）
Write-Host "📤 推送到 GitHub 仓库 $RepoName ..." -ForegroundColor Cyan
Write-Host "   提示：GitHub Token 粘贴后不会显示，直接输完回车即可`n" -ForegroundColor Gray

try {
    git push -u origin main --force 2>&1
} catch {
    Write-Host "❌ 推送失败: $($_.Exception.Message)" -ForegroundColor Red
    exit 1
}

Write-Host "`n✅ 推送成功！" -ForegroundColor Green

# 4) 开启 GitHub Pages（REST API，需要 Token）
$pagesToken = Read-Host -Prompt "`n🔑 粘贴你的 GitHub Personal Access Token (需要 repo 权限)" -AsSecureString
$tokenPlain = [System.Net.NetworkCredential]::new("", $pagesToken).Password

if (-not $tokenPlain) {
    Write-Host "`n⚠️  没提供 Token，跳过自动开启 Pages" -ForegroundColor Yellow
    Write-Host "   请手动开启：https://github.com/$GITHUB_USER/$RepoName/settings/pages" -ForegroundColor Gray
    Write-Host "   Source = Deploy from a branch, Branch = main / /root" -ForegroundColor Gray
} else {
    Write-Host "🌐 自动开启 GitHub Pages ..." -ForegroundColor Cyan
    $headers = @{
        Authorization = "Bearer $tokenPlain"
        Accept        = "application/vnd.github+json"
        "X-GitHub-Api-Version" = "2022-11-28"
    }
    $body = @{ source = @{ branch = "main"; path = "/" } } | ConvertTo-Json -Depth 3
    try {
        Invoke-RestMethod -Method Post -Headers $headers -Uri "https://api.github.com/repos/$GITHUB_USER/$RepoName/pages" -Body $body -ContentType "application/json" -ErrorAction Stop | Out-Null
        Write-Host "✅ Pages 开启成功！" -ForegroundColor Green
    } catch {
        Write-Host "⚠️  自动开启失败（可能仓库不存在或 Token 权限不足）" -ForegroundColor Yellow
        Write-Host "   手动开：https://github.com/$GITHUB_USER/$RepoName/settings/pages" -ForegroundColor Gray
    }
}

Write-Host "`n=========================================" -ForegroundColor Green
Write-Host " 永久在线地址（等 1-3 分钟生效）：" -ForegroundColor Green
Write-Host "  $PagesUrl" -ForegroundColor Cyan
Write-Host "=========================================`n" -ForegroundColor Green
