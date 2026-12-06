package com.smartinventory.config;

import com.smartinventory.model.Role;
import com.smartinventory.model.User;
import com.smartinventory.repository.RoleRepository;
import com.smartinventory.repository.UserRepository;
import org.junit.jupiter.api.Test;
import org.mockito.ArgumentCaptor;
import org.springframework.boot.test.context.runner.ApplicationContextRunner;
import org.springframework.core.env.SystemEnvironmentPropertySource;
import org.springframework.security.crypto.bcrypt.BCryptPasswordEncoder;
import org.springframework.security.crypto.password.PasswordEncoder;

import java.util.Map;
import java.util.Optional;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.anyString;
import static org.mockito.Mockito.*;

class DevDataSeederTest {
    @Test
    void localDefaultsStillWork() {
        checkPasswords(Map.of(), Map.of("admin", "Admin@123", "tester", "Tester@123", "staff", "Staff@123"));
    }

    @Test
    void codespacesEnvironmentOverridesPublicDefaultsAndRerunPreservesAccounts() {
        checkPasswords(Map.of(
                "APP_DEMO_ADMIN_PASSWORD", "private-admin-123!",
                "APP_DEMO_MANAGER_PASSWORD", "private-manager-123!",
                "APP_DEMO_STAFF_PASSWORD", "private-staff-123!"
        ), Map.of("admin", "private-admin-123!", "tester", "private-manager-123!", "staff", "private-staff-123!"));
    }

    private void checkPasswords(Map<String, Object> environment, Map<String, String> passwords) {
        UserRepository users = mock(UserRepository.class);
        RoleRepository roles = mock(RoleRepository.class);
        PasswordEncoder encoder = new BCryptPasswordEncoder(4);
        when(roles.findByName(anyString())).thenAnswer(invocation -> {
            Role role = new Role();
            role.setName(invocation.getArgument(0));
            return Optional.of(role);
        });
        new ApplicationContextRunner()
                .withInitializer(context -> {
                    context.getEnvironment().setActiveProfiles("dev");
                    context.getEnvironment().getPropertySources().addFirst(
                            new SystemEnvironmentPropertySource("demo-environment", environment));
                })
                .withBean(UserRepository.class, () -> users)
                .withBean(RoleRepository.class, () -> roles)
                .withBean(PasswordEncoder.class, () -> encoder)
                .withUserConfiguration(DevDataSeeder.class)
                .run(context -> {
                    assertNull(context.getStartupFailure());
                    DevDataSeeder seeder = context.getBean(DevDataSeeder.class);
                    seeder.run();
                    ArgumentCaptor<User> saved = ArgumentCaptor.forClass(User.class);
                    verify(users, times(3)).save(saved.capture());
                    for (User user : saved.getAllValues()) {
                        assertTrue(encoder.matches(passwords.get(user.getUsername()), user.getPasswordHash()));
                    }
                    when(users.existsByUsername(anyString())).thenReturn(true);
                    seeder.run();
                    verify(users, times(3)).save(any(User.class));
                });
    }
}
