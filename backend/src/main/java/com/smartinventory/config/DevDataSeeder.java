package com.smartinventory.config;

import com.smartinventory.model.Role;
import com.smartinventory.model.User;
import com.smartinventory.repository.RoleRepository;
import com.smartinventory.repository.UserRepository;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.boot.CommandLineRunner;
import org.springframework.context.annotation.Profile;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Component;

import java.util.Set;

/**
 * Creates sample accounts on startup (dev profile only) so the login API has
 * accounts to authenticate against during local development.
 *
 * <p>Development credentials:
 * <pre>
 *   1. Quản trị viên: username: admin   | password: Admin@123   (Role: ADMIN)
 *   2. Quản lý kho:   username: tester  | password: Tester@123  (Role: MANAGER)
 *   3. Nhân viên:     username: staff   | password: Staff@123   (Role: STAFF)
 * </pre>
 */
@Component
@Profile("dev")
public class DevDataSeeder implements CommandLineRunner {

    private static final Logger log = LoggerFactory.getLogger(DevDataSeeder.class);

    private final UserRepository userRepository;
    private final RoleRepository roleRepository;
    private final PasswordEncoder passwordEncoder;

    // Demo công khai dùng mật khẩu riêng; local vẫn giữ các giá trị mặc định.
    @Value("${app.demo.admin-password:Admin@123}")
    private String adminPassword;

    @Value("${app.demo.manager-password:Tester@123}")
    private String managerPassword;

    @Value("${app.demo.staff-password:Staff@123}")
    private String staffPassword;

    public DevDataSeeder(UserRepository userRepository,
                          RoleRepository roleRepository,
                          PasswordEncoder passwordEncoder) {
        this.userRepository = userRepository;
        this.roleRepository = roleRepository;
        this.passwordEncoder = passwordEncoder;
    }

    @Override
    public void run(String... args) {
        seedUserIfNotExists("admin", "admin@smartinventory.vn", adminPassword, "ADMIN");
        seedUserIfNotExists("tester", "tester@smartinventory.vn", managerPassword, "MANAGER");
        seedUserIfNotExists("staff", "staff@smartinventory.vn", staffPassword, "STAFF");
    }

    private void seedUserIfNotExists(String username, String email, String rawPassword, String roleName) {
        if (userRepository.existsByUsername(username)) {
            return;
        }

        Role role = roleRepository.findByName(roleName)
                .orElse(null);

        if (role == null) {
            log.warn("Role '{}' not found in database. Skipping seed for user '{}'.", roleName, username);
            return;
        }

        User user = new User();
        user.setUsername(username);
        user.setEmail(email);
        user.setPasswordHash(passwordEncoder.encode(rawPassword));
        user.setActive(true);
        user.setRoles(Set.of(role));

        userRepository.save(user);
        log.info("Seeded development user '{}' (role: {}) for login testing.", username, roleName);
    }
}
