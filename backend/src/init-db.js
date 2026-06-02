import fs from "fs";
import path from "path";
import dotenv from "dotenv";
import { fileURLToPath } from "url";
import { pool } from "./db.js";

dotenv.config();

const __filename = fileURLToPath(import.meta.url);
const __dirname = path.dirname(__filename);
const schemaPath = path.resolve(__dirname, "../schema.sql");

async function run() {
  try {
    const sql = fs.readFileSync(schemaPath, "utf8");
    await pool.query(sql);
    console.log("Database schema initialized successfully.");
  } catch (error) {
    console.error("Failed to initialize schema:", error.message);
    process.exitCode = 1;
  } finally {
    await pool.end();
  }
}

run();
