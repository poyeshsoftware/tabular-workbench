/** Target column. The canonical name is always recognized. */
export interface Field {
  name: string;
  aliases?: readonly string[];
  optional?: boolean;
}
export interface Plan {
  unused: string[];
  indices: Record<string, number | undefined>;
  mapRow<T>(row: readonly T[]): Record<string, T | undefined>;
}
/** Resolve a header once. Throws on ambiguous mappings, missing required fields or unexpected row widths. */
export declare function planHeaders(headers: readonly string[], fields: readonly Field[], options?: {strict?: boolean}): Plan;
