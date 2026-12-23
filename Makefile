COVERAGE ?= 90
RUNTIMES ?= $(shell dotnet msbuild Project.props -getProperty:RuntimeIdentifiers | tr -d '\r' | tr ';' ' ')
SBOM ?= dist/template-csharp.cdx.json

export DOTNET_CLI_TELEMETRY_OPTOUT := 1
export DOTNET_NOLOGO := 1

ifneq ($(wildcard .dotnet/dotnet),)
export DOTNET_ROOT := $(CURDIR)/.dotnet
export PATH := $(DOTNET_ROOT):$(PATH)
endif

projects := $(wildcard src/*/*.csproj)

.PHONY: check setup fmt lint test audit lock build sbom

check: lint test audit

setup:
	dotnet --version > /dev/null 2>&1 || { mkdir -p .dotnet && curl -fsSL -o .dotnet/dotnet-install.sh https://dot.net/v1/dotnet-install.sh && bash .dotnet/dotnet-install.sh --jsonfile global.json --install-dir .dotnet --no-path; }
	PATH="$(CURDIR)/.dotnet:$$PATH" dotnet restore --locked-mode
	PATH="$(CURDIR)/.dotnet:$$PATH" dotnet tool restore

fmt:
	dotnet restore --locked-mode
	dotnet format --no-restore

lint:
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
	jq --slurpfile reviewed .github/licenses.json '.components |= map(select("\(.name)@\(.version)" as $$key | $$reviewed[0] | has($$key) | not))' obj/template-csharp.cdx.json > obj/unreviewed.cdx.json
	jq -f .github/licenses.jq obj/unreviewed.cdx.json

lock:
	dotnet restore --force-evaluate

build:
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

-include project.mk
