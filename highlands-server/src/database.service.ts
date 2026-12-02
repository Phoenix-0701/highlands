import { Injectable, OnApplicationShutdown, ServiceUnavailableException, ConflictException, HttpException } from '@nestjs/common';
import { createPool, type Pool, type PoolConnection, type RowDataPacket, type ResultSetHeader } from 'mysql2/promise';

type Value = string | number | null;
type Row = Record<string, unknown>;
export class DatabaseError extends Error {
  constructor(readonly errno: number, readonly code: string, message: string) { super(message); }
}
export class SqlSession {
  constructor(private readonly connection: Pool | PoolConnection) {}
  async query<T extends Row = Row>(sql: string, params: Value[] = []): Promise<T[]> {
    const [rows] = await this.connection.execute<RowDataPacket[]>(sql, params);
    return rows as T[];
  }
  async write(sql: string, params: Value[] = []): Promise<ResultSetHeader> {
    const [result] = await this.connection.execute<ResultSetHeader>(sql, params);
    return result;
  }
  async callSets(name: string, params: unknown[] = []): Promise<Row[][]> {
    if (!/^sp_[A-Za-z0-9_]+$/i.test(name)) throw new Error('Tên thủ tục không hợp lệ.');
    const [sets] = await this.connection.query(`CALL ${name}(${params.map(() => '?').join(',')})`, params);
    // CALL without SELECT returns a ResultSetHeader instead of an array.
    if (!Array.isArray(sets)) return [];
    return sets.filter(Array.isArray) as Row[][];
  }
  async call(name: string, params: unknown[] = []): Promise<Row[]> {
    return (await this.callSets(name, params))[0] ?? [];
  }
}
@Injectable()
export class DatabaseService implements OnApplicationShutdown {
  private connectionPool?: Pool;
  private pool(): Pool {
    if (!process.env.DB_PASSWORD || process.env.DB_ENGINE !== 'mysql') throw new ServiceUnavailableException('Chưa cấu hình MySQL. Chạy npm run setup tại thư mục gốc.');
    this.connectionPool ??= createPool({
      host: process.env.DB_HOST ?? '127.0.0.1', port: Number(process.env.DB_PORT ?? 3306),
      database: process.env.DB_NAME ?? 'Highland_coffee', user: process.env.DB_USER ?? 'highlands_app',
      password: process.env.DB_PASSWORD, charset: 'utf8mb4_0900_ai_ci', timezone: 'Z',
      dateStrings: true, decimalNumbers: true, connectionLimit: 10, waitForConnections: true,
      queueLimit: 100, connectTimeout: 5000, multipleStatements: false,
    });
    return this.connectionPool;
  }
  async query<T extends Row = Row>(sql: string, params: Value[] = []): Promise<T[]> {
    try { return await new SqlSession(this.pool()).query<T>(sql, params); } catch (e) { return this.rethrow(e); }
  }
  async call(name: string, params: unknown[] = []): Promise<Row[]> {
    try { return await new SqlSession(this.pool()).call(name, params); } catch (e) { return this.rethrow(e); }
  }
  // Serialize app mutations for one demo customer, then commit/rollback on ONE connection.
  async transaction<T>(customer: number, action: (sql: SqlSession) => Promise<T>): Promise<T> {
    let connection: PoolConnection | undefined;
    let locked = false;
    const key = `highlands:${customer}`;
    try {
      connection = await this.pool().getConnection();
      const sql = new SqlSession(connection);
      const [lock] = await sql.query('SELECT GET_LOCK(?, 5) AS acquired', [key]);
      locked = Number(lock?.acquired) === 1;
      if (!locked) throw new ConflictException('Khách hàng đang có thao tác khác. Vui lòng thử lại.');
      await connection.beginTransaction();
      try { const result = await action(sql); await connection.commit(); return result; }
      catch (e) { await connection.rollback(); throw e; }
    } catch (e) { return this.rethrow(e); }
    finally {
      if (connection) {
        if (locked) {
          try { await connection.query('SELECT RELEASE_LOCK(?)', [key]); }
          catch { connection.destroy(); connection = undefined; }
        }
        connection?.release();
      }
    }
  }
  private rethrow(error: unknown): never {
    if (error instanceof HttpException || error instanceof DatabaseError) throw error;
    const e = error as { errno?: number; code?: string; sqlMessage?: string; message?: string } | null | undefined;
    console.error('[DatabaseService]', {
      errno: e?.errno ?? 0,
      code: e?.code ?? '',
      message: e?.sqlMessage ?? e?.message ?? String(error),
    });
    throw new DatabaseError(e?.errno ?? 0, e?.code ?? '', e?.sqlMessage ?? e?.message ?? 'Không kết nối được MySQL. Kiểm tra Docker và cấu hình.');
  }
  async onApplicationShutdown() { if (this.connectionPool) await this.connectionPool.end(); }
}
