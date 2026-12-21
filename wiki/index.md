---
okf_version: "0.2"
name: bobo-frames
description: "Public docs for Bobo Frames, a World of Warcraft addon for decorative panels: how the addon works, how to develop it and facts about the Forever client."
knowledge_base_version: 1.4.0
---

# bobo-frames knowledge base

This directory is the public documentation for Bobo Frames, a World of Warcraft addon for decorative panels, backgrounds and borders. It is an OKF bundle.

It holds facts only: what the addon does today, how to develop it and how the game client behaves. Decisions and their reasons, plans, ideas and spikes are kept outside this repo. Where the guide below mentions recording a decision, record only its result here, as a description of how the addon works.

<!-- knowledge-base:authoring-guide:start -->
## Before you consider a task done

If you are an agent that just changed code or behavior in this repo, do not stop at the code change. Check whether anything you did is durable enough to belong here (a decision, an API shape, a gotcha, a root cause) and update this base before calling the task finished.

## Which base owns what

A repo can hold more than one base. A base is any directory whose `index.md` carries `okf_version`, usually `wiki`, `docs` or `knowledge`. Knowledge about a piece of code belongs in the nearest base walking up from that code: a package with its own base owns its knowledge and everything else falls to the base at the repo root.

## How to add or update knowledge here

This is a plain [OKF](https://github.com/GoogleCloudPlatform/open-knowledge-format/blob/main/SPEC.md) bundle: Markdown files with YAML frontmatter, versioned in git. No special tool is required to read or edit it. Any agent or person can create, edit or delete files here directly.

- **Concept docs** are any `.md` file in this directory (or subdirectories) other than `index.md` and `log.md`. Each one must start with frontmatter:
  ```yaml
  ---
  type: "Note"        # required, a freeform label such as "API Endpoint", "Runbook", "Decision" or "Playbook"
  title: "..."         # recommended
  description: "..."   # recommended, one sentence
  ---
  ```
- **Prefer editing an existing doc** over creating a near-duplicate one. Skim this directory first.
- **Link between docs** with normal Markdown links. Bundle-relative paths (e.g. `/topics/foo.md`) are preferred over `../` relatives.
- **Record changes in `log.md`**: add a dated, newest-first bullet describing what changed (see that file for the format).
- **List new docs in `index.md`** under Contents so a reader can find them from the entry point.
<!-- knowledge-base:authoring-guide:end -->

## Contents

* [Usage](./usage.md) - installing the addon, creating panels, using themes, the library and profiles in the editor, and reading the log
* [API](./api.md) - how another addon creates and manages panels, and how the editor's features map to the API
* [Architecture](./architecture.md) - layers, files, load order, engine, saved data, editor and events
* [Development](./development.md) - running the addon from a clone, running the tests, building the zip, making a release, reloading changes and inspecting frames
* [Forever client notes](./forever-client.md) - client facts that matter to addon code, with sources
* [Update log](./log.md) - chronological history of changes to this base
