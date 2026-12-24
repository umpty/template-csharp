COVERAGE ?= 90
SHELL := bash
DOTNET := $(or $(wildcard .dotnet/dotnet),dotnet)
RUNTIMES ?= $(shell $(DOTNET) msbuild Project.props -getProperty:RuntimeIdentifiers | tr -d '\r' | tr ';' ' ')
SBOM ?= dist/template-csharp.cdx.json
settings := Nullable EnableNETAnalyzers AnalysisLevel EnforceCodeStyleInBuild CheckForOverflowUnderflow TreatWarningsAsErrors

export DOTNET_CLI_TELEMETRY_OPTOUT := 1
export DOTNET_NOLOGO := 1
ifneq ($(OS),Windows_NT)
export PWD := $(CURDIR)
endif

ifneq ($(wildcard .dotnet/dotnet),)
export DOTNET_ROOT := $(CURDIR)/.dotnet
export PATH := $(DOTNET_ROOT):$(PATH)
endif

projects := $(wildcard src/*/*.csproj)
programs = $(foreach project,$(projects),$(if $(findstring Exe,$(shell $(DOTNET) msbuild $(project) -getProperty:OutputType)),$(dir $(project))))
packages = $$(dotnet nuget locals global-packages --list | sed 's/^[^:]*: //; s/\r$$//; s|\\|/|g')
shipped = $(if $(1),jq -n -r --slurpfile sbom obj/template-csharp.cdx.json --arg root "$(packages)" -f .github/notices.jq $(1),true) | .github/notices.sh

.PHONY: check setup fmt lint test audit lock build sbom notices

check: lint test audit

setup:
	dotnet --version > /dev/null 2>&1 || .github/sdk.sh
	PATH="$(CURDIR)/.dotnet:$$PATH" dotnet restore --locked-mode
	PATH="$(CURDIR)/.dotnet:$$PATH" dotnet tool restore

fmt:
	dotnet restore --locked-mode
	dotnet format --no-restore --exclude-diagnostics CA2007

lint:
	git grep --untracked -nE -e '#[[:space:]]*(pragma[[:space:]]+warning|nullable)[[:space:]]+disable' --or \( -e 'SuppressMessage(Attribute)?[[:space:]]*\(' --and --not -e 'Justification[[:space:]]*=[[:space:]]*"[^"]' \) --or -e '^(([^/"]|/[^/])*[^[:alnum:]_/"])?unsafe([^[:alnum:]_]|$$)' -- '*.cs'; test $$? -eq 1
	git grep --untracked -niE -e 'NoWarn|WarningLevel|CodeAnalysisRuleSet|(GlobalAnalyzer|Editor)ConfigFiles' --or \( -e 'WarningsNotAsErrors' --and --not -e '^[[:space:]]*<WarningsNotAsErrors>\$$\(WarningsNotAsErrors\);NU1900;NU1901;NU1902;NU1903;NU1904;NU1905</WarningsNotAsErrors>[[:space:]]*$$' --and --not -e '^[[:space:]]*<MSBuildWarningsNotAsErrors>\$$\(MSBuildWarningsNotAsErrors\);NU1900;NU1901;NU1902;NU1903;NU1904;NU1905</MSBuildWarningsNotAsErrors>[[:space:]]*$$' \) --or \( -e 'TreatWarningsAsErrors' --and --not -e '^[[:space:]]*<(MSBuild)?TreatWarningsAsErrors>true</(MSBuild)?TreatWarningsAsErrors>[[:space:]]*$$' \) -- '*.csproj' '*.props' '*.targets' '*.mk'; test $$? -eq 1
	git grep --untracked -niE -e '^[[:space:]]*root[[:space:]]*=' --or -e 'generated_code' --or -e ':[[:space:]]*(none|silent|suggestion|refactoring|hidden|info|default)[[:space:]]*$$' --or \( -e 'severity[[:space:]]*=' --and --not -e 'severity[[:space:]]*=[[:space:]]*(warning|error)[[:space:]]*$$' \) -- '*/.editorconfig' '*.globalconfig'; test $$? -eq 1
	set -o pipefail; { echo Directory.Build.props; git ls-files --cached --others --exclude-standard '*.csproj'; } | while IFS= read -r project; do \
		found=$$(dotnet msbuild "$$project" -p:Configuration=Release $(addprefix -getProperty:,$(settings)) < /dev/null) && jq -c --arg project "$$project" '.Properties + {$$project}' <<< "$$found" || { echo "$$project: $$found" >&2; exit 1; }; \
	done | jq -r -s '.[0] as $$set | [.[1:][] | . as $$found | $$set | del(.project) | to_entries[] | select(($$found[.key] | ascii_downcase) != (.value | ascii_downcase)) | "\($$found.project): \(.key) is \"\($$found[.key])\", has to be \"\(.value)\""] | if length > 0 then join("\n") + "\n" | halt_error(1) else empty end'
	dotnet build --configuration Release -p:RestoreLockedMode=true
	dotnet format --verify-no-changes --no-restore

test:
	rm -rf TestResults
	dotnet test --configuration Debug -p:RestoreLockedMode=true --results-directory TestResults --coverlet --coverlet-output-format cobertura
	dotnet reportgenerator "-reports:TestResults/**/coverage.cobertura.*.xml" -targetdir:TestResults -reporttypes:TextSummary -verbosity:Warning minimumCoverageThresholds:lineCoverage=$(COVERAGE) || { cat TestResults/Summary.txt; echo "line coverage is below $(COVERAGE) percent" >&2; exit 1; }
	for name in $(basename $(notdir $(projects))); do \
		grep -rq "<package name=\"$$name\"" TestResults || { echo "no test loads $$name" >&2; exit 1; }; \
	done

audit:
	dotnet restore --locked-mode --force -p:FailOnAudit=true
	$(MAKE) sbom SBOM=obj/template-csharp.cdx.json
	jq -f .github/licenses.jq obj/template-csharp.cdx.json
	set -o pipefail; $(call shipped,$(addsuffix obj/project.assets.json,$(programs))) obj/NOTICES

lock:
	dotnet restore --force-evaluate

build:
	test -n "$(RUNTIMES)"
	rm -rf dist publish
	mkdir dist
	dotnet pack --configuration Release -p:RestoreLockedMode=true --output dist
	for project in $(projects); do \
		case "$$(dotnet msbuild $$project -getProperty:OutputType)" in *Exe*) ;; *) continue ;; esac; \
		for runtime in $(RUNTIMES); do \
			dotnet publish $$project --configuration Release --runtime $$runtime -p:RestoreLockedMode=true --output publish/$$runtime || exit 1; \
		done; \
	done

sbom:
	rm -f $(SBOM)
	mkdir -p obj $(dir $(SBOM))
	dotnet restore --locked-mode
	dotnet CycloneDX $(wildcard *.slnx) --disable-package-restore --exclude-test-projects --spec-version 1.5 --output-format Json --output obj --filename sbom.json --set-name template-csharp --set-version "$$(dotnet msbuild Project.props -getProperty:Version)"
	jq --slurpfile reviewed .github/licenses.json -f .github/sbom.jq obj/sbom.json > $(SBOM)

notices:
	test -n "$(programs)" || test ! -d publish
	$(MAKE) sbom SBOM=obj/template-csharp.cdx.json
	set -o pipefail; $(call shipped,$(foreach program,$(programs),$(program)obj/project.assets.json $(or $(wildcard $(program)obj/Release/*/*/*.deps.json),$(error run make build first)))) NOTICES

-include project.mk
