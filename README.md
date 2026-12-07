# Mufi Specifications 
---

This repository is responsible as being a source to contain all specification docs for Mufi-Lang's roadmap. The repo contains a 
`template.typ` which will be used to have a consistent professional format for all documents. 

## Requirements 

- [Typst v0.15.0](https://typst.app) 
- [Inter Font](https://fonts.google.com/specimen/Inter)


## How to Use

In order to use `template.typ` you will want to use the following as an example: 

```typ 
#import "template.typ": mufi-doc

#show: mufi-doc.with(
  title: "test",
  subtitle: "subtitle",
  author: "Name",
  version: "0.1.0",
  status: "Draft",
  document-id: "MUFI-VM-001",
  category: "Virtual Machine Architecture",
  abstract: [
    This document describes something
  ],
)
```

For example to compile `src/test.typ`, we would run the following command: 

```bash
$ typst compile src/test.typ out/test.pdf
```


Everything in this repo is licensed under CC-BY-SA 4.0.
