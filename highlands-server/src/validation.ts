import { BadRequestException } from '@nestjs/common';

export function text(
  value: unknown,
  field: string,
  max: number,
  required = false,
): string | null {
  if (value == null || value === '') {
    if (required)
      throw new BadRequestException(`${field} không được để trống.`);
    return null;
  }
  if (typeof value !== 'string' || value.length > max)
    throw new BadRequestException(
      `${field} phải là chuỗi tối đa ${max} ký tự.`,
    );
  const result = value.trim();
  if (required && !result)
    throw new BadRequestException(`${field} không được để trống.`);
  return result || null;
}

export function choice(
  value: unknown,
  field: string,
  values: readonly string[],
  fallback?: string,
): string {
  const result = value == null || value === '' ? fallback : value;
  if (typeof result !== 'string' || !values.includes(result))
    throw new BadRequestException(`${field} không hợp lệ.`);
  return result;
}

export function number(
  value: unknown,
  field: string,
  min = 0,
  max = 9999999999.99,
  optional = true,
): number | null {
  if (value == null || value === '') {
    if (!optional)
      throw new BadRequestException(`${field} không được để trống.`);
    return null;
  }
  if (
    (typeof value !== 'number' && typeof value !== 'string') ||
    (typeof value === 'string' && !value.trim())
  )
    throw new BadRequestException(`${field} phải là số.`);
  const result = Number(value);
  if (
    !Number.isFinite(result) ||
    result < min ||
    result > max ||
    Math.abs(result * 100 - Math.round(result * 100)) > 0.0001
  ) {
    throw new BadRequestException(
      `${field} phải từ ${min} đến ${max}, tối đa 2 chữ số thập phân.`,
    );
  }
  return result;
}

export function date(value: unknown, field: string): Date {
  if (typeof value !== 'string' || !/^\d{4}-\d{2}-\d{2}$/.test(value))
    throw new BadRequestException(`${field} phải có định dạng YYYY-MM-DD.`);
  const result = new Date(`${value}T00:00:00.000Z`);
  if (
    !Number.isFinite(result.getTime()) ||
    result.toISOString().slice(0, 10) !== value ||
    value < '2020-01-01' ||
    value > '2100-12-31'
  ) {
    throw new BadRequestException(
      `${field} phải là ngày hợp lệ từ năm 2020 đến 2100.`,
    );
  }
  return result;
}

export function range(from: unknown, to: unknown): [Date, Date] {
  const a = date(from, 'Từ ngày'),
    b = date(to, 'Đến ngày');
  if (a > b) throw new BadRequestException('Từ ngày không được sau đến ngày.');
  return [a, b];
}

export const TYPES = ['MON_NUOC', 'BANH_NGOT'] as const;
export const STATUSES = ['Đang bán', 'Hết hàng', 'Ngừng kinh doanh'] as const;
