# Sidebar Office

A macOS 14+ office picker built on [SidebarShell](https://github.com/VedaantS/SidebarShell). Docs, Slides, Sheets, and PDF start as pinned tabs and are also available from the new-tab picker (Command-T). Each mode launches a native LibreOffice editor in a separate window.

| Mode | Editor | Format | Editing |
| --- | --- | --- | --- |
| Docs | Writer | DOCX | System fonts, line spacing, columns, images, tables, and rich text |
| Slides | Impress | PPTX | Slide backgrounds, draggable text boxes, system fonts, SVGs, and images |
| Sheets | Calc | XLSX | Cell formulas, references, charts, and multiple worksheets |
| PDF | Draw | PDF | Page backgrounds, movable text and graphics, SVGs, and images |

## Run on macOS

Install the Xcode Command Line Tools and [LibreOffice](https://www.libreoffice.org/download/download-libreoffice/). Install Pandoc for Markdown import. With Homebrew:

```sh
brew install --cask libreoffice
brew install pandoc
swift run SidebarOffice
```

LibreOffice can live in `/Applications` or `~/Applications`. Sidebar Office also checks `PATH` for `soffice` and `pandoc`. SwiftPM resolves SidebarShell at the revision specified in `Package.swift`.

## Work with files

- **Docs, Slides, and Sheets** open files or start new documents. Use **File → Save As** in LibreOffice and select DOCX, PPTX, or XLSX.
- **Import Markdown** converts GitHub-flavored Markdown to an editable DOCX or PPTX. It supports headings, lists, tables, emphasis, links, code, and images as supported by each target format. Keep relative image paths beside the source. Use headings to start new slides, then position objects and set backgrounds in Impress.
- **PDF** opens existing PDFs for page editing or starts a new Draw layout. Use **File → Export As → Export as PDF** to save it. Keep an editable ODG copy for future revisions. To produce a PDF from a slide deck or another saved Office file, use **Export Office File to PDF** in the PDF tab.

Calc uses LibreOffice's formula engine. Compatibility with Excel-specific formulas and VBA varies. Draw reconstructs page objects when opening an existing PDF, so layout and font substitution can vary. For editable slide structure and transitions, keep the original presentation and export PDF copies as needed.
