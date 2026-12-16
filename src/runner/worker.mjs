import { runMufi } from "./runtime.mjs";

let compiler;

self.onmessage = async ({ data: { source, files } }) => {
  try {
    if (!compiler) {
      const response = await fetch(new URL("./mufiz.wasm", import.meta.url));
      if (!response.ok) throw new Error(`Could not load MufiZ (HTTP ${response.status}).`);
      compiler = await WebAssembly.compile(await response.arrayBuffer());
    }
    const result = await runMufi(compiler, {
      args: ["-r", "example.mufi"],
      files: { ...files, "example.mufi": source },
    });
    self.postMessage({
      code: result.code,
      stdout: result.stdout,
      stderr: [result.stderr, result.error].filter(Boolean).join("\n"),
    });
  } catch (error) {
    self.postMessage({ code: null, stdout: "", stderr: error.message });
  }
};
