// TypeScript 7 is the native (Go) compiler and ships no JavaScript API.
// typescript-eslint (used by eslint-config-next) still needs one, so its
// packages get the official TS 6 compatibility build as a private
// dependency, while Next.js and `tsc` keep using TypeScript 7.
// See https://devblogs.microsoft.com/typescript/announcing-typescript-7-0/
const TS6 = "npm:@typescript/typescript6@^6.0.2";

const needsTs6Api = (name) =>
  name === "typescript-eslint" ||
  name === "ts-api-utils" ||
  name.startsWith("@typescript-eslint/");

function readPackage(pkg) {
  if (needsTs6Api(pkg.name) && pkg.peerDependencies?.typescript) {
    delete pkg.peerDependencies.typescript;
    if (pkg.peerDependenciesMeta) delete pkg.peerDependenciesMeta.typescript;
    pkg.dependencies = { ...pkg.dependencies, typescript: TS6 };
  }
  return pkg;
}

module.exports = { hooks: { readPackage } };
