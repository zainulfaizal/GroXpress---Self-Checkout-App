<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Mail;
use Illuminate\Support\Str;
use App\Models\User;

// Handles customer registration, login, logout, and password reset.
class AuthController extends Controller
{
    // REGISTER
    // Register a new customer account.
    public function register(Request $request)
    {
        // Validate registration data before creating account.
        $request->validate([
            'name' => 'required|string|max:255',
            'email' => 'required|email|unique:users,email',
            'password' => 'required|min:6',
        ]);

        // Save the customer with hashed password.
        $user = User::create([
            'name' => trim($request->name),
            'email' => trim($request->email),
            'password' => Hash::make($request->password),
            'role' => 'customer',
        ]);

        // Create API token for Flutter authentication.
        $token = $user->createToken('groxpress_token')->plainTextToken;

        return response()->json([
            'success' => true,
            'token' => $token,
            'user' => $user,
        ], 201);
    }

    // LOGIN
    // Check login details and create a Sanctum token.
    public function login(Request $request)
    {
        $request->validate([
            'email' => 'required|email',
            'password' => 'required',
        ]);

        $user = User::where('email', trim($request->email))->first();

        // Reject login if email or password is incorrect.
        if (!$user || !Hash::check($request->password, $user->password)) {
            return response()->json([
                'success' => false,
                'message' => 'Invalid credentials',
            ], 401);
        }

        $token = $user->createToken('groxpress_token')->plainTextToken;

        return response()->json([
            'success' => true,
            'token' => $token,
            'user' => $user,
        ]);
    }

    // LOGOUT
    // Delete the current login token.
    public function logout(Request $request)
    {
        $request->user()->currentAccessToken()?->delete();

        return response()->json([
            'success' => true,
            'message' => 'Logged out successfully',
        ]);
    }

    // FORGOT PASSWORD - SEND TOKEN TO EMAIL
    // Create a reset token and send it to the user email.
    public function forgotPassword(Request $request)
    {
        $request->validate([
            'email' => 'required|email',
        ]);

        $user = User::where('email', trim($request->email))->first();

        if (!$user) {
            return response()->json([
                'success' => true,
                'message' => 'If the email exists, a reset token has been sent.',
            ]);
        }

        // Generate simple token for FYP email reset flow.
        $plainToken = strtoupper(Str::random(6));

        // Save hashed token, not plain token, into database.
        DB::table('password_reset_tokens')->updateOrInsert(
            ['email' => $user->email],
            [
                'token' => Hash::make($plainToken),
                'created_at' => now(),
            ]
        );

        try {
            // Send token email using configured SMTP such as Mailtrap.
            Mail::raw(
                "Hello {$user->name},\n\nYour GroXpress password reset token is:\n\n{$plainToken}\n\nThis token is valid for 30 minutes.\n\nIgnore this email if you did not request a password reset.",
                function ($message) use ($user) {
                    $message->to($user->email)
                        ->subject('GroXpress Reset Password Token');
                }
            );
        } catch (\Exception $e) {
            return response()->json([
                'success' => false,
                'message' => 'Email failed: ' . $e->getMessage(),
            ], 500);
        }

        return response()->json([
            'success' => true,
            'message' => 'Reset token sent to email',
        ]);
    }

    // RESET PASSWORD
    // Validate reset token and save the new password.
    public function resetPassword(Request $request)
    {
        $request->validate([
            'email' => 'required|email',
            'token' => 'required|string',
            'password' => 'required|min:6|confirmed',
        ]);

        $email = trim($request->email);

        $row = DB::table('password_reset_tokens')
            ->where('email', $email)
            ->first();

        if (!$row) {
            return response()->json([
                'success' => false,
                'message' => 'Invalid token',
            ], 400);
        }

        // Token can only be used within 30 minutes.
        if (!$row->created_at || now()->diffInMinutes($row->created_at) > 30) {
            DB::table('password_reset_tokens')
                ->where('email', $email)
                ->delete();

            return response()->json([
                'success' => false,
                'message' => 'Token expired',
            ], 400);
        }

        // Compare entered token with the hashed token in database.
        if (!Hash::check($request->token, $row->token)) {
            return response()->json([
                'success' => false,
                'message' => 'Incorrect token',
            ], 400);
        }

        $user = User::where('email', $email)->first();

        if (!$user) {
            return response()->json([
                'success' => false,
                'message' => 'User not found',
            ], 404);
        }

        // Save the new password securely using hash.
        $user->password = Hash::make($request->password);
        $user->save();

        DB::table('password_reset_tokens')
            ->where('email', $email)
            ->delete();

        return response()->json([
            'success' => true,
            'message' => 'Password reset successful',
        ]);
    }
}