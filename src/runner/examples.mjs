const blocks = document.querySelectorAll("main pre > code[data-lang]");
const buttons = [];
let worker;

function appendOutput(result, label, text) {
  if (!text) return;
  const title = document.createElement("strong");
  title.textContent = label;
  const output = document.createElement("pre");
  output.textContent = text;
  result.append(title, output);
}

function execute(source, files) {
  return new Promise((resolve, reject) => {
    worker ??= new Worker(new URL("./worker.mjs", import.meta.url), { type: "module" });
    const finish = (error, data) => {
      clearTimeout(timeout);
      worker.onmessage = worker.onerror = worker.onmessageerror = null;
      if (error) {
        worker.terminate();
        worker = undefined;
        reject(error);
      } else resolve(data);
    };
    const timeout = setTimeout(() => finish(new Error("The example stopped after 15 seconds.")), 15000);
    worker.onmessage = ({ data }) => finish(null, data);
    worker.onerror = () => finish(new Error("Could not start the MufiZ worker."));
    worker.onmessageerror = () => finish(new Error("Could not read the MufiZ result."));
    worker.postMessage({ source, files });
  });
}

for (const codeBlock of blocks) {
  const source = codeBlock.textContent;
  const pre = codeBlock.parentElement;
  const toolbar = document.createElement("div");
  toolbar.className = "example-toolbar";
  const copy = document.createElement("button");
  copy.type = "button";
  copy.className = "example-copy";
  copy.title = "Copy code";
  copy.setAttribute("aria-label", "Copy code");
  const feedback = document.createElement("span");
  feedback.setAttribute("role", "status");
  let resetFeedback;
  copy.onclick = async () => {
    clearTimeout(resetFeedback);
    try {
      await navigator.clipboard.writeText(source);
      feedback.textContent = "Copied";
    } catch {
      const selection = window.getSelection();
      const range = document.createRange();
      range.selectNodeContents(codeBlock);
      selection?.removeAllRanges();
      selection?.addRange(range);
      feedback.textContent = "Code selected. Use your copy shortcut.";
    }
    resetFeedback = setTimeout(() => { feedback.textContent = ""; }, 3000);
  };
  toolbar.append(feedback, copy);
  pre.before(toolbar);

  if (codeBlock.dataset.lang !== "mufi") continue;
  const button = document.createElement("button");
  button.type = "button";
  button.className = "example-run";
  button.textContent = "▶ Run";
  button.setAttribute("aria-label", "Run Mufi example");
  toolbar.insertBefore(button, copy);
  const result = document.createElement("div");
  result.className = "example-result";
  result.setAttribute("role", "status");
  pre.after(result);
  buttons.push(button);

  button.onclick = async () => {
    if (button.disabled) return;
    buttons.forEach((control) => { control.disabled = true; });
    button.textContent = "Running…";
    result.textContent = "Running example…";
    try {
      const files = {};
      const dependency = codeBlock.closest("[data-example-import]")?.dataset.exampleImport;
      if (dependency) {
        const file = document.getElementById(`example-file-${dependency}`);
        const contents = file?.querySelector('pre > code[data-lang="mufi"]')?.textContent;
        if (contents === undefined) throw new Error(`Missing example file: ${dependency}.`);
        files[dependency] = contents;
      }
      const { code, stdout, stderr } = await execute(source, files);
      result.replaceChildren();
      appendOutput(result, "Output", stdout);
      appendOutput(result, "Diagnostics", stderr);
      if (!result.childNodes.length)
        result.textContent = code === 0 ? "Finished with no output." : "The example failed.";
      else if (code !== 0)
        result.append(code === null ? "Execution failed." : `Exit status ${code}.`);
    } catch (error) {
      result.textContent = error.message;
    } finally {
      button.textContent = "▶ Run";
      buttons.forEach((control) => { control.disabled = false; });
    }
  };
}
