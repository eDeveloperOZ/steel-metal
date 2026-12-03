#!/bin/sh
# SPDX-FileCopyrightText: Copyright (c) 2026 Skild AI and the Steel contributors
# SPDX-License-Identifier: Apache-2.0

set -eu
cd "$(dirname "$0")"

exec swift run -c release --package-path Viewer steel-viewer edit "$@"
