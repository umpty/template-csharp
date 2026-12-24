[.components[]? | select(.scope == "excluded") | ."bom-ref"] as $excluded
| def readable: .licenses | length == 1 and (.[0].license.id // .[0].expression) != null;
  ([.components[]? | select(.scope != "excluded" and (readable | not)) | "\(.name)@\(.version)"]) as $unreadable
| (($reviewed[0] | keys) - $unreadable) as $unused
| if $unused != [] then
    ".github/licenses.json names packages that are absent or have a readable license:\n\($unused | join("\n"))\n" | halt_error(1)
  else . end
| .components = [
    .components[]?
    | select(.scope != "excluded")
    | $reviewed[0]["\(.name)@\(.version)"] as $license
    | if $license then .licenses = [{expression: $license}] else . end
  ]
| .dependencies = [
    .dependencies[]?
    | select(.ref as $ref | $excluded | index([$ref]) | not)
    | if .dependsOn then .dependsOn -= $excluded else . end
  ]
