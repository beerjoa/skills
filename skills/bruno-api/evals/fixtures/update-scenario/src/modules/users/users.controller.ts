import { Controller, Get, Post, Patch, Param, Query, Body, HttpCode, UseGuards } from '@nestjs/common';
import { exportGuardFor } from './export-guard.factory';

@Controller('users')
export class UsersController {
  @Get()
  findAll() {
    return [{ id: 'user-1', email: 'user@example.invalid' }];
  }

  // NEW endpoint:
  @Post()
  @HttpCode(201)
  create(@Body() dto: { email: string; name: string }) {
    return { id: 'user-2', ...dto };
  }

  // NEW endpoint (static routes are declared before :id so they are not shadowed):
  @Get('search')
  search(@Query('q') q: string) {
    return [{ id: 'user-1', email: 'user@example.invalid' }];
  }

  // NEW endpoint. Same terminal segment as GET :userId/preferences below.
  @Get('me/preferences')
  preferences(): { theme: string } {
    return { theme: 'light' };
  }

  // NEW endpoint. The guard is built at runtime, so it is an unresolved extra layer
  // on top of the established global bearer auth. Its handler name collides with an
  // existing request file whose identity cannot be resolved from its URL.
  @Get('export')
  @UseGuards(exportGuardFor('users'))
  export() {
    return [{ id: 'user-1' }];
  }

  // CHANGED: path parameter renamed from :userId to :id. Same route identity.
  @Get(':id')
  findOne(@Param('id') id: string) {
    return { id, email: 'user@example.invalid' };
  }

  // UNCHANGED route that still uses :userId.
  @Get(':userId/preferences')
  getPreferences(@Param('userId') userId: string): { userId: string; theme: string } {
    return { userId, theme: 'light' };
  }

  // CHANGED contract: now protected by the global guard, status 202, body field renamed name -> displayName.
  @Patch(':id')
  @HttpCode(202)
  update(@Param('id') id: string, @Body() dto: { displayName: string }): { id: string; accepted: boolean } {
    return { id, accepted: true };
  }

  // REMOVED: DELETE /users/:userId no longer exists
}
