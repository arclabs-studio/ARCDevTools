#!/bin/sh
set -e

echo "🚀 [ci_post_clone] Starting post-clone setup..."
echo "   Branch:    ${CI_BRANCH:-unknown}"
echo "   Workflow:  ${CI_WORKFLOW:-unknown}"
echo "   Build #:   ${CI_BUILD_NUMBER:-unknown}"
echo "   Commit:    ${CI_COMMIT:-unknown}"

echo ""
echo "📦 Verifying Package.resolved is present..."
# Xcode Cloud runs ci_scripts with this directory as the working directory, not
# the repository root. Anchor every path to the primary repository clone.
REPO_ROOT="${CI_PRIMARY_REPOSITORY_PATH:-$PWD}"
RESOLVED=$(find "$REPO_ROOT" -maxdepth 6 \
  \( -name .git -o -name .build -o -name ARCDevTools \) -prune -o \
  -path "*.xcworkspace/xcshareddata/swiftpm/Package.resolved" -print | head -1)
if [ -z "$RESOLVED" ]; then
  echo "❌ Package.resolved not found — SPM dependencies may fail to resolve"
  exit 1
fi
echo "✅ Package.resolved found: ${RESOLVED#"$REPO_ROOT"/}"

echo ""
echo "🔍 Installing pinned SwiftLint..."
# Pinned via .arc-tool-versions (ARCDevTools/configs/tool-versions) and
# installed into .arc-tools/bin. Do NOT `brew install swiftlint` — brew has no
# versioned formula, so it drifts to latest and produces lint results that
# disagree with developer machines and GitHub Actions.
if [ -x "$REPO_ROOT/ARCDevTools/scripts/install-tools.sh" ]; then
  # Never fatal: a tooling hiccup here must not take an archive down with it
  # (`set -e` is on).
  #
  # Deliberately NOT symlinked into /usr/local/bin — that directory is not
  # writable by the Xcode Cloud build user, and the `ln` failed a whole archive
  # in FavRes. Anything that needs the pinned binary resolves it at
  # "$REPO_ROOT/.arc-tools/bin/swiftlint".
  if (cd "$REPO_ROOT" && ./ARCDevTools/scripts/install-tools.sh swiftlint); then
    echo "✅ SwiftLint $("$REPO_ROOT/.arc-tools/bin/swiftlint" version) (pinned, at .arc-tools/bin)"
  else
    echo "⚠️  Pinned SwiftLint install failed — continuing."
  fi
else
  echo "⚠️  ARCDevTools/scripts/install-tools.sh not found."
  echo "    Is the ARCDevTools submodule checked out? Falling back to PATH."
  command -v swiftlint >/dev/null 2>&1 && echo "   SwiftLint $(swiftlint version) (unpinned)"
fi

echo ""
echo "✅ Post-clone setup complete"
