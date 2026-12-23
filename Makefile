.PHONY: check setup fmt lint test audit lock

check: lint test audit

setup:
	dotnet restore --locked-mode

fmt:
	dotnet format

lint:
	dotnet build --configuration Release -p:RestoreLockedMode=true
	dotnet format --verify-no-changes --no-restore

test:
	dotnet test -p:RestoreLockedMode=true --coverlet --coverlet-threshold 90 --coverlet-threshold-type line --coverlet-threshold-stat total

audit:
	dotnet restore --locked-mode --force

lock:
	dotnet restore --force-evaluate
