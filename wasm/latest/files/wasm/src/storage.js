// Names of what Redmine keeps in the browser. IndexedDB, the Origin Private
// File System and localStorage are shared by the whole origin: name them after
// the directory where Redmine is served, such as /redmine.wasm/7.0/, so that
// the builds in other directories, such as of other versions of Redmine, keep
// theirs apart. In the top directory, the names are the prefixes themselves.
export const storageName = (prefix, baseURL) => {
  const path = baseURL.pathname.replace(/[^A-Za-z0-9]+/g, "-").replace(/^-+|-+$/g, "");
  return path ? `${prefix}-${path}` : prefix;
};
