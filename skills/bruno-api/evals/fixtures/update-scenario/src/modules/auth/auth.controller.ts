import { Controller, Post, HttpCode, Body } from '@nestjs/common';
import { Public } from './public.decorator';

@Controller('auth')
export class AuthController {
  @Public()
  @Post('signup')
  @HttpCode(201)
  signup(@Body() dto: { email: string; password: string }) {
    return { id: 'user-1', email: dto.email, accessToken: 'synthetic-access-token' };
  }

  @Public()
  @Post('login')
  @HttpCode(200)
  login(@Body() dto: { email: string; password: string }) {
    return { accessToken: 'synthetic-access-token', refreshToken: 'synthetic-refresh-token' };
  }

  // NEW endpoint (protected by the global guard):
  @Post('logout')
  @HttpCode(200)
  logout() {
    return { message: 'Logged out' };
  }
}
