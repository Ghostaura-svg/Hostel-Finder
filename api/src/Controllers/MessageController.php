<?php
declare(strict_types=1);

/**
 * Real-time MySQL-backed Seeker <-> Owner in-app messaging controller.
 */
final class MessageController
{
    /**
     * GET /v1/messages/threads
     * Returns all message threads for the authenticated seeker or owner.
     */
    public static function threads(PDO $pdo): never
    {
        $user = Auth::requireUser($pdo, ['seeker', 'owner']);
        $uid = (int)$user['id'];
        $isOwner = $user['role'] === 'owner';

        $col = $isOwner ? 'm.owner_id' : 'm.seeker_id';
        $otherJoin = $isOwner ? 'm.seeker_id' : 'm.owner_id';

        $stmt = $pdo->prepare(
            "SELECT
                m.hostel_id,
                m.seeker_id,
                m.owner_id,
                h.name AS hostel_name,
                h.area AS hostel_area,
                c.name AS hostel_city,
                other_u.id AS other_user_id,
                other_u.name AS other_name,
                other_u.phone AS other_phone,
                other_u.role AS other_role,
                MAX(m.id) AS last_message_id,
                SUM(CASE WHEN m.sender_id != ? AND m.read_at IS NULL THEN 1 ELSE 0 END) AS unread_count
             FROM messages m
             INNER JOIN hostels h ON h.id = m.hostel_id
             INNER JOIN cities c ON c.id = h.city_id
             INNER JOIN users other_u ON other_u.id = {$otherJoin}
             WHERE {$col} = ?
             GROUP BY m.hostel_id, m.seeker_id, m.owner_id, h.name, h.area, c.name, other_u.id, other_u.name, other_u.phone, other_u.role
             ORDER BY last_message_id DESC"
        );
        $stmt->execute([$uid, $uid]);
        $rows = $stmt->fetchAll();

        if (empty($rows)) {
            Response::json(['unread_total' => 0, 'data' => []]);
        }

        $lastIds = array_map(fn($r) => (int)$r['last_message_id'], $rows);
        $inLast = implode(',', array_fill(0, count($lastIds), '?'));
        $lastStmt = $pdo->prepare("SELECT id, sender_id, body, created_at FROM messages WHERE id IN ($inLast)");
        $lastStmt->execute($lastIds);
        $lastMap = [];
        foreach ($lastStmt->fetchAll() as $lm) {
            $lastMap[(int)$lm['id']] = $lm;
        }

        $hIds = array_values(array_unique(array_map(fn($r) => (int)$r['hostel_id'], $rows)));
        $imgs = PublicHostelController::fetchImagesMap($pdo, $hIds);

        $unreadTotal = 0;
        $data = array_map(function ($r) use ($lastMap, $imgs, $uid, &$unreadTotal) {
            $lid = (int)$r['last_message_id'];
            $hid = (int)$r['hostel_id'];
            $lm = $lastMap[$lid] ?? ['sender_id' => 0, 'body' => '', 'created_at' => null];
            $unread = (int)$r['unread_count'];
            $unreadTotal += $unread;
            return [
                'hostel_id'     => $hid,
                'hostel_name'   => $r['hostel_name'],
                'hostel_area'   => $r['hostel_area'],
                'hostel_city'   => $r['hostel_city'],
                'cover_photo'   => $imgs[$hid][0] ?? Helpers::imageUrl(null),
                'seeker_id'     => (int)$r['seeker_id'],
                'owner_id'      => (int)$r['owner_id'],
                'other_user_id' => (int)$r['other_user_id'],
                'other_name'    => $r['other_name'],
                'other_phone'   => $r['other_phone'] ?? '',
                'other_role'    => $r['other_role'],
                'last_message'  => $lm['body'],
                'last_from_me'  => (int)$lm['sender_id'] === $uid,
                'last_at'       => Helpers::formatRelativeTime($lm['created_at']),
                'unread_count'  => $unread,
            ];
        }, $rows);

        Response::json([
            'unread_total' => $unreadTotal,
            'data'         => $data,
        ]);
    }

    /**
     * GET /v1/messages/thread?hostel_id=1&other_user_id=2
     */
    public static function thread(PDO $pdo): never
    {
        $user = Auth::requireUser($pdo, ['seeker', 'owner']);
        $uid = (int)$user['id'];
        $hostelId = (int)(Request::query('hostel_id', '0'));
        $otherId = (int)(Request::query('other_user_id', '0'));

        if ($hostelId <= 0) {
            Response::error('Valid hostel_id is required.', 422);
        }

        $hStmt = $pdo->prepare('SELECT id, owner_id, name FROM hostels WHERE id = ? AND deleted_at IS NULL LIMIT 1');
        $hStmt->execute([$hostelId]);
        $hostel = $hStmt->fetch();
        if (!$hostel) {
            Response::error('Hostel not found.', 404);
        }

        if ($user['role'] === 'seeker') {
            $seekerId = $uid;
            $ownerId = (int)$hostel['owner_id'];
        } else {
            $ownerId = (int)$hostel['owner_id'];
            if ($ownerId !== $uid) {
                Response::error('You can only view messages for your own hostels.', 403);
            }
            $seekerId = $otherId;
            if ($seekerId <= 0) {
                Response::error('Valid other_user_id (seeker) is required.', 422);
            }
        }

        // Mark incoming messages as read
        $pdo->prepare(
            'UPDATE messages SET read_at = NOW()
             WHERE hostel_id = ? AND seeker_id = ? AND owner_id = ? AND sender_id != ? AND read_at IS NULL'
        )->execute([$hostelId, $seekerId, $ownerId, $uid]);

        $stmt = $pdo->prepare(
            'SELECT m.id, m.sender_id, m.body, m.read_at, m.created_at, u.name AS sender_name
             FROM messages m
             INNER JOIN users u ON u.id = m.sender_id
             WHERE m.hostel_id = ? AND m.seeker_id = ? AND m.owner_id = ?
             ORDER BY m.id ASC
             LIMIT 200'
        );
        $stmt->execute([$hostelId, $seekerId, $ownerId]);
        $rows = $stmt->fetchAll();

        Response::json([
            'hostel_id'   => $hostelId,
            'hostel_name' => $hostel['name'],
            'seeker_id'   => $seekerId,
            'owner_id'    => $ownerId,
            'data'        => array_map(fn($r) => [
                'id'          => (int)$r['id'],
                'sender_id'   => (int)$r['sender_id'],
                'sender_name' => $r['sender_name'],
                'from_me'     => (int)$r['sender_id'] === $uid,
                'body'        => $r['body'],
                'is_read'     => $r['read_at'] !== null,
                'created_at'  => Helpers::formatRelativeTime($r['created_at']),
            ], $rows),
        ]);
    }

    /**
     * POST /v1/messages
     * Body: { hostel_id, body, other_user_id (required when sender is owner) }
     */
    public static function send(PDO $pdo): never
    {
        Helpers::rateLimit($pdo, 'message', 40, 300);
        $user = Auth::requireUser($pdo, ['seeker', 'owner']);
        $uid = (int)$user['id'];
        $b = Request::body();

        $hostelId = (int)($b['hostel_id'] ?? 0);
        $otherId = (int)($b['other_user_id'] ?? ($b['seeker_id'] ?? 0));
        $body = trim((string)($b['body'] ?? ''));

        if ($hostelId <= 0) {
            Response::error('Hostel is required.', 422);
        }
        if (mb_strlen($body) < 1 || mb_strlen($body) > 1500) {
            Response::error('Message must be between 1 and 1500 characters.', 422);
        }

        $hStmt = $pdo->prepare('SELECT id, owner_id, name, status FROM hostels WHERE id = ? AND deleted_at IS NULL LIMIT 1');
        $hStmt->execute([$hostelId]);
        $hostel = $hStmt->fetch();
        if (!$hostel) {
            Response::error('Hostel not found.', 404);
        }

        if ($user['role'] === 'seeker') {
            $seekerId = $uid;
            $ownerId = (int)$hostel['owner_id'];
            $recipientId = $ownerId;
        } else {
            $ownerId = (int)$hostel['owner_id'];
            if ($ownerId !== $uid) {
                Response::error('You can only reply to messages on your own hostels.', 403);
            }
            if ($otherId <= 0) {
                Response::error('Seeker recipient is required.', 422);
            }
            $chk = $pdo->prepare('SELECT id FROM users WHERE id = ? AND role = "seeker" AND deleted_at IS NULL LIMIT 1');
            $chk->execute([$otherId]);
            if (!$chk->fetch()) {
                Response::error('Seeker not found.', 404);
            }
            $seekerId = $otherId;
            $recipientId = $seekerId;
        }

        $ins = $pdo->prepare(
            'INSERT INTO messages (hostel_id, seeker_id, owner_id, sender_id, body) VALUES (?, ?, ?, ?, ?)'
        );
        $ins->execute([$hostelId, $seekerId, $ownerId, $uid, $body]);
        $msgId = (int)$pdo->lastInsertId();

        $preview = mb_strlen($body) > 90 ? mb_substr($body, 0, 87) . '...' : $body;
        Helpers::notify(
            $pdo,
            $recipientId,
            'new_message',
            'Message from ' . $user['name'] . ' (' . $hostel['name'] . ')',
            $preview,
            ['hostel_id' => $hostelId, 'other_user_id' => $uid]
        );

        Response::json([
            'message' => [
                'id'          => $msgId,
                'sender_id'   => $uid,
                'sender_name' => $user['name'],
                'from_me'     => true,
                'body'        => $body,
                'is_read'     => false,
                'created_at'  => 'Just now',
            ],
        ], 201);
    }
}
