import * as SQLite from 'expo-sqlite';
import type { FsrsCardState, SectionProgressRecord, SyncOutboxEvent } from '@ayahatlas/shared-types';

/**
 * Local-first SQLite Persistence Layer (ADR-005).
 * Stores verified offline pack tables, settings, progress, FSRS schedules, and transactional Outbox.
 */
const DB_NAME = 'ayahatlas_local.db';

export async function openLocalDatabase() {
  const db = await SQLite.openDatabaseAsync(DB_NAME);
  await db.execAsync(`
    PRAGMA journal_mode = WAL;
    CREATE TABLE IF NOT EXISTS local_settings (
      key TEXT PRIMARY KEY,
      value_json TEXT NOT NULL,
      updated_at TEXT NOT NULL
    );
    CREATE TABLE IF NOT EXISTS local_section_progress (
      edition_id TEXT NOT NULL,
      node_id TEXT NOT NULL,
      payload_json TEXT NOT NULL,
      updated_at TEXT NOT NULL,
      PRIMARY KEY (edition_id, node_id)
    );
    CREATE TABLE IF NOT EXISTS local_fsrs_schedules (
      target_id TEXT PRIMARY KEY,
      due_at TEXT NOT NULL,
      payload_json TEXT NOT NULL
    );
    CREATE TABLE IF NOT EXISTS sync_outbox (
      event_id TEXT PRIMARY KEY,
      entity_type TEXT NOT NULL,
      payload_json TEXT NOT NULL,
      created_at TEXT NOT NULL,
      synced_at TEXT
    );
  `);
  return db;
}

export async function persistProgressAndOutbox(
  progress: SectionProgressRecord,
  schedule: FsrsCardState,
  event: SyncOutboxEvent
): Promise<void> {
  const db = await openLocalDatabase();
  await db.withTransactionAsync(async () => {
    await db.runAsync(
      `INSERT OR REPLACE INTO local_section_progress (edition_id, node_id, payload_json, updated_at) VALUES (?, ?, ?, ?)`,
      progress.edition_id,
      progress.node_id,
      JSON.stringify(progress),
      progress.updated_at
    );
    await db.runAsync(
      `INSERT OR REPLACE INTO local_fsrs_schedules (target_id, due_at, payload_json) VALUES (?, ?, ?)`,
      schedule.target_id,
      schedule.due_at,
      JSON.stringify(schedule)
    );
    await db.runAsync(
      `INSERT OR IGNORE INTO sync_outbox (event_id, entity_type, payload_json, created_at, synced_at) VALUES (?, ?, ?, ?, NULL)`,
      event.event_id,
      event.entity_type,
      JSON.stringify(event.payload),
      event.created_at
    );
  });
}
