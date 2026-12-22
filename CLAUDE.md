@AGENTS.md

## Only for Claude

- The files in `.claude/rules/` load by themselves when you work on matching files. You don't need to open them first.
- In a cloud session there is no Mac and no Xcode. Test EditCore with the Docker command above, and let CI build the rest.
- Don't say that something works on iPhone, iPad or Mac until the CI job "App" is green. If only the Linux tests ran, say exactly that.
