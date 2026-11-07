<?php

namespace Tests;

use Illuminate\Foundation\Testing\TestCase as BaseTestCase;

abstract class TestCase extends BaseTestCase
{
    protected function setUp(): void
    {
        parent::setUp();

        // Symfony simule par défaut un navigateur en anglais (« en-us ») ; un vrai client sans en-tête reçoit du français.
        $this->withServerVariables(['HTTP_ACCEPT_LANGUAGE' => 'fr']);
    }
}
