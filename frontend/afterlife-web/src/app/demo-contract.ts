import { DEMO_PEOPLE } from './demo-memories.ts';
import type { DemoMemory } from './demo-memories.ts';

export function isDemoMemory(value: unknown): value is DemoMemory {
  if (typeof value !== 'object' || value === null) return false;
  const item = value as Record<string, unknown>;
  return Number.isSafeInteger(item['id']) && Number(item['id']) > 0 &&
    DEMO_PEOPLE.some(person => person.id === item['narratorId']) &&
    ['Histórias', 'Tradições', 'Lugares'].includes(String(item['category'])) &&
    ['title', 'person', 'narrator', 'text', 'year'].every(key => typeof item[key] === 'string') &&
    /^\d{4}$/.test(String(item['year'])) && Array.isArray(item['paragraphs']) &&
    item['paragraphs'].every(paragraph => typeof paragraph === 'string');
}

export function isDemoMemoryList(value: unknown): value is DemoMemory[] {
  return Array.isArray(value) && value.every(isDemoMemory) && new Set(value.map(item => item.id)).size === value.length;
}

