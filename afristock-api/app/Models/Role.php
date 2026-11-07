<?php

namespace App\Models;

use App\Support\Permissions;
use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Model;

#[Fillable(['entreprise_id', 'code', 'nom', 'permissions'])]
class Role extends Model
{
    protected function casts(): array
    {
        return ['permissions' => 'array'];
    }

    public function aPermission(string $code): bool
    {
        $permissions = $this->permissions ?? [];

        return in_array(Permissions::ALL, $permissions, true) || in_array($code, $permissions, true);
    }
}
