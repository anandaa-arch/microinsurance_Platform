// scripts/fix-headers.js (ESM)
import { readFileSync, writeFileSync } from "node:fs";
import { join } from "node:path";

const files = [
  { file: "contracts/ClaimsProcessor.sol", pragma: "^0.8.19" },
  { file: "contracts/OracleIntegration.sol", pragma: "^0.8.19" },
  { file: "contracts/TokenRewards.sol", pragma: "^0.8.19", spdxOnly: true }
];

files.forEach(({ file, pragma, spdxOnly }) => {
  const filePath = join(process.cwd(), file);
  const content = readFileSync(filePath, "utf8");
  let updated = content;
  if (!content.includes("// SPDX-License-Identifier:")) {
    const header = spdxOnly
      ? `// SPDX-License-Identifier: MIT\n\n`
      : `// SPDX-License-Identifier: MIT\npragma solidity ${pragma};\n\n`;
    updated = header + content;
  }
  if (updated !== content) {
    writeFileSync(filePath, updated);
    console.log(`Fixed ${file}`);
  } else {
    console.log(`No change: ${file}`);
  }
});
