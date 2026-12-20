import { CanActivate } from '@nestjs/common';

// Resolved at runtime from configuration; the effective auth requirement cannot be read from source.
export function exportGuardFor(scope: string): CanActivate {
  return { canActivate: () => Boolean(process.env['EXPORT_' + scope.toUpperCase()]) };
}
