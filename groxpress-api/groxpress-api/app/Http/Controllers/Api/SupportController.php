<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\CustomerSupport;
use App\Models\CustomerSupportMessage;
use Illuminate\Http\Request;

class SupportController extends Controller
{
    private function ensureStaff(Request $request)
    {
        $user = $request->user();
        $role = strtolower(trim((string) ($user->role ?? 'customer')));
        $allowed = in_array($role, ['admin', 'staff', 'manager'], true);

        if (!$allowed) {
            return response()->json([
                'success' => false,
                'message' => 'Forbidden: admin/staff/manager only',
            ], 403);
        }

        return null;
    }

    private function isStaff(Request $request): bool
    {
        $user = $request->user();
        $role = strtolower(trim((string) ($user->role ?? 'customer')));
        return in_array($role, ['admin', 'staff', 'manager'], true);
    }

    // POST /api/support/tickets
    public function createTicket(Request $request)
    {
        $request->validate([
            'issue_type' => 'required|string|max:100',
            'description' => 'required|string',
        ]);

        $ticket = CustomerSupport::create([
            'user_id' => $request->user()->id,
            'assigned_to_user_id' => null,
            'issue_type' => $request->issue_type,
            'description' => $request->description,
            'status' => 'open',
            'resolved_at' => null,
        ]);

        return response()->json([
            'success' => true,
            'ticket_id' => $ticket->id,
            'data' => $ticket,
        ], 201);
    }

    // GET /api/support/tickets
    // customer -> own tickets only
    // staff -> can also use this if needed, but admin screens should still use /admin/support/tickets
    public function myTickets(Request $request)
    {
        $user = $request->user();
        $isStaff = $this->isStaff($request);

        $query = CustomerSupport::with(['user', 'assignedTo'])
            ->orderByDesc('updated_at')
            ->orderByDesc('created_at');

        if (!$isStaff) {
            $query->where('user_id', $user->id);
        }

        if ($request->filled('status')) {
            $query->where('status', $request->status);
        }

        return response()->json([
            'success' => true,
            'data' => $query->get(),
        ]);
    }

    // GET /api/admin/support/tickets?status=open|in_progress|resolved&q=keyword
    public function listTickets(Request $request)
    {
        if ($deny = $this->ensureStaff($request)) {
            return $deny;
        }

        $query = CustomerSupport::with(['user', 'assignedTo'])
            ->orderByDesc('updated_at')
            ->orderByDesc('created_at');

        if ($request->filled('status')) {
            $query->where('status', $request->status);
        }

        if ($request->filled('q')) {
            $keyword = trim((string) $request->q);

            $query->where(function ($sub) use ($keyword) {
                $sub->where('issue_type', 'like', "%{$keyword}%")
                    ->orWhere('description', 'like', "%{$keyword}%")
                    ->orWhere('id', $keyword);
            });
        }

        return response()->json([
            'success' => true,
            'data' => $query->paginate(20),
        ]);
    }

    // GET /api/admin/support/tickets/{id}
    public function showTicket(Request $request, $id)
    {
        if ($deny = $this->ensureStaff($request)) {
            return $deny;
        }

        $ticket = CustomerSupport::with(['user', 'assignedTo'])->find($id);

        if (!$ticket) {
            return response()->json([
                'success' => false,
                'message' => 'Ticket not found',
            ], 404);
        }

        return response()->json([
            'success' => true,
            'data' => $ticket,
        ]);
    }

    // PATCH /api/admin/support/tickets/{id}/assign
    public function assignTicket(Request $request, $id)
    {
        if ($deny = $this->ensureStaff($request)) {
            return $deny;
        }

        $ticket = CustomerSupport::find($id);

        if (!$ticket) {
            return response()->json([
                'success' => false,
                'message' => 'Ticket not found',
            ], 404);
        }

        $request->validate([
            'assigned_to_user_id' => 'nullable|exists:users,id',
        ]);

        $ticket->assigned_to_user_id = $request->assigned_to_user_id;
        $ticket->save();

        return response()->json([
            'success' => true,
            'data' => $ticket->load(['user', 'assignedTo']),
        ]);
    }

    // PATCH /api/admin/support/tickets/{id}/status
    public function updateStatus(Request $request, $id)
    {
        if ($deny = $this->ensureStaff($request)) {
            return $deny;
        }

        $ticket = CustomerSupport::find($id);

        if (!$ticket) {
            return response()->json([
                'success' => false,
                'message' => 'Ticket not found',
            ], 404);
        }

        $request->validate([
            'status' => 'required|string|max:50|in:open,in_progress,resolved',
        ]);

        $status = $request->status;

        $ticket->status = $status;
        $ticket->resolved_at = $status === 'resolved' ? now() : null;
        $ticket->save();

        return response()->json([
            'success' => true,
            'data' => $ticket,
        ]);
    }

    // GET /api/support/tickets/{id}/messages
    public function messages(Request $request, $id)
    {
        $ticket = CustomerSupport::with([
            'user',
            'assignedTo',
            'messages.sender',
        ])->find($id);

        if (!$ticket) {
            return response()->json([
                'success' => false,
                'message' => 'Ticket not found',
            ], 404);
        }

        $user = $request->user();
        $isStaff = $this->isStaff($request);

        if (!$isStaff && (int) $ticket->user_id !== (int) $user->id) {
            return response()->json([
                'success' => false,
                'message' => 'Forbidden',
            ], 403);
        }

        return response()->json([
            'success' => true,
            'ticket' => $ticket->only([
                'id',
                'user_id',
                'assigned_to_user_id',
                'issue_type',
                'description',
                'status',
                'resolved_at',
                'created_at',
                'updated_at',
            ]),
            'ticket_user' => $ticket->user,
            'assigned_to' => $ticket->assignedTo,
            'data' => $ticket->messages,
        ]);
    }

    // POST /api/support/tickets/{id}/messages
    public function sendMessage(Request $request, $id)
    {
        $ticket = CustomerSupport::find($id);

        if (!$ticket) {
            return response()->json([
                'success' => false,
                'message' => 'Ticket not found',
            ], 404);
        }

        $request->validate([
            'message' => 'required|string',
        ]);

        $user = $request->user();
        $isStaff = $this->isStaff($request);

        if (!$isStaff && (int) $ticket->user_id !== (int) $user->id) {
            return response()->json([
                'success' => false,
                'message' => 'Forbidden',
            ], 403);
        }

        $message = CustomerSupportMessage::create([
            'ticket_id' => $ticket->id,
            'sender_user_id' => $user->id,
            'message' => $request->message,
        ]);

        if ($isStaff) {
            if (!$ticket->assigned_to_user_id) {
                $ticket->assigned_to_user_id = $user->id;
            }

            if ($ticket->status === 'open') {
                $ticket->status = 'in_progress';
            }

            $ticket->save();
        } else {
            if ($ticket->status === 'resolved') {
                $ticket->status = 'open';
                $ticket->resolved_at = null;
                $ticket->save();
            }
        }

        return response()->json([
            'success' => true,
            'data' => $message->load('sender'),
        ], 201);
    }
}