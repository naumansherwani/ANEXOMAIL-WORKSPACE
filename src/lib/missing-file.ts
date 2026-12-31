/** Is this error a file of the site that could not be loaded (an old page after a new install), and nothing else? The words of Chrome, Firefox, Safari and the build tool. */
export function isMissingFile(e: unknown): boolean {
  const t = e instanceof Error ? e.message : typeof e === "string" ? e : "";
  return /dynamically imported module|importing a module script|unable to preload css|error loading|chunkloaderror/i.test(t);
}
