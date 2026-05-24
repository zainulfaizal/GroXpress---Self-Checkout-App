<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Faq;
use Illuminate\Http\Request;

// Handles FAQ content for customer view and admin management.
class FaqController extends Controller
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

    // GET /api/faqs (public or protected - you choose)
    // Show active FAQs for customers.
    public function index(Request $request)
    {
        $q = trim((string) $request->query('q', ''));
        $category = trim((string) $request->query('category', ''));

        $query = Faq::query()->where('is_active', true);

        if ($category !== '' && strtolower($category) !== 'all') {
            $query->where('category', $category);
        }

        if ($q !== '') {
            $query->where(function ($sub) use ($q) {
                $sub->where('question', 'like', "%{$q}%")
                    ->orWhere('answer', 'like', "%{$q}%")
                    ->orWhere('category', 'like', "%{$q}%");
            });
        }

        $faqs = $query
            ->orderBy('sort_order')
            ->orderBy('id')
            ->get();

        return response()->json(['success' => true, 'data' => $faqs]);
    }

    // ADMIN CRUD

    // GET /api/admin/faqs
    // Show all FAQs for admin management.
    public function adminList(Request $request)
    {
        if ($deny = $this->ensureStaff($request)) return $deny;

        $q = trim((string) $request->query('q', ''));

        $query = Faq::query();

        if ($q !== '') {
            $query->where(function ($sub) use ($q) {
                $sub->where('question', 'like', "%{$q}%")
                    ->orWhere('answer', 'like', "%{$q}%")
                    ->orWhere('category', 'like', "%{$q}%");
            });
        }

        $faqs = $query->orderBy('sort_order')->orderBy('id')->get();

        return response()->json(['success' => true, 'data' => $faqs]);
    }

    // POST /api/admin/faqs
    // Create a new FAQ.
    public function store(Request $request)
    {
        if ($deny = $this->ensureStaff($request)) return $deny;

        $request->validate([
            'category' => 'required|string|max:120',
            'question' => 'required|string|max:255',
            'answer' => 'required|string',
            'is_active' => 'nullable|boolean',
            'sort_order' => 'nullable|integer|min:0',
        ]);

        $faq = Faq::create([
            'category' => $request->category,
            'question' => $request->question,
            'answer' => $request->answer,
            'is_active' => $request->boolean('is_active', true),
            'sort_order' => (int) ($request->sort_order ?? 0),
        ]);

        return response()->json(['success' => true, 'data' => $faq], 201);
    }

    // PUT /api/admin/faqs/{id}
    // Update an existing FAQ.
    public function update(Request $request, $id)
    {
        if ($deny = $this->ensureStaff($request)) return $deny;

        $faq = Faq::find($id);
        if (!$faq) return response()->json(['success' => false, 'message' => 'FAQ not found'], 404);

        $request->validate([
            'category' => 'sometimes|required|string|max:120',
            'question' => 'sometimes|required|string|max:255',
            'answer' => 'sometimes|required|string',
            'is_active' => 'sometimes|required|boolean',
            'sort_order' => 'sometimes|required|integer|min:0',
        ]);

        $faq->update($request->only(['category', 'question', 'answer', 'is_active', 'sort_order']));

        return response()->json(['success' => true, 'data' => $faq]);
    }

    // DELETE /api/admin/faqs/{id}
    // Delete selected FAQ.
    public function destroy(Request $request, $id)
    {
        if ($deny = $this->ensureStaff($request)) return $deny;

        $faq = Faq::find($id);
        if (!$faq) return response()->json(['success' => false, 'message' => 'FAQ not found'], 404);

        $faq->delete();
        return response()->json(['success' => true, 'message' => 'FAQ deleted']);
    }
}