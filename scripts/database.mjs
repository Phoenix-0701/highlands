import path from "node:path";
import { mysql, config, root } from "./mysql.mjs";
import { apply, provision } from "./import-demo.mjs";
if (process.argv[2] !== "update")
  throw new Error("Dùng db:import-demo, db:update hoặc db:check.");
const db = await mysql.createConnection(config(true));
try {
  if (process.env.DB_NAME !== "Highland_coffee")
    throw new Error("Chưa chuyển sang Highland_coffee.");
  await apply(db, path.join(root, "database/app-support.sql"));
  await provision(db);
} finally {
  await db.end();
}
