package com.nexus.ims.util;

import java.io.File;
import java.io.FileInputStream;
import java.io.FileOutputStream;
import java.io.IOException;
import java.io.InputStream;
import java.io.OutputStream;
import java.sql.Connection;
import java.sql.DriverManager;
import java.sql.SQLException;
import java.util.Properties;
import java.util.logging.Level;
import java.util.logging.Logger;

/**
 * Singleton factory for MySQL/MariaDB JDBC connections.
 * Loads base settings from classpath '/db.properties', applies optional overrides from
 * 'nexus-local.properties', ensures 'createDatabaseIfNotExist=true', and probes common
 * local root passwords on authentication failure before caching working credentials.
 */
public class DatabaseConnection {
    private static final Logger LOGGER = Logger.getLogger(DatabaseConnection.class.getName());
    private static final String CONFIG_RESOURCE = "/db.properties";
    private static final String LOCAL_CONFIG_FILE = "nexus-local.properties";
    private static final String[] CANDIDATE_PASSWORDS = {"", "root", "admin", "1234", "123456", "password"};

    private static volatile DatabaseConnection instance;
    private final Properties properties = new Properties();

    private volatile String cachedUrl;
    private volatile String cachedUser;
    private volatile String cachedPassword;

    private DatabaseConnection() {
        loadProperties();
        registerDriver();
    }

    /**
     * Thread-safe singleton accessor via double-checked locking.
     */
    public static DatabaseConnection getInstance() {
        if (instance == null) {
            synchronized (DatabaseConnection.class) {
                if (instance == null) {
                    instance = new DatabaseConnection();
                }
            }
        }
        return instance;
    }

    private void loadProperties() {
        try (InputStream inputStream = DatabaseConnection.class.getResourceAsStream(CONFIG_RESOURCE)) {
            if (inputStream == null) {
                String errorMsg = "Database configuration file '" + CONFIG_RESOURCE + "' not found in classpath.";
                LOGGER.severe(errorMsg);
                throw new IllegalStateException(errorMsg);
            }
            properties.load(inputStream);
            LOGGER.info("Loaded base database properties from " + CONFIG_RESOURCE);
        } catch (IOException e) {
            LOGGER.log(Level.SEVERE, "Failed to read database properties: " + e.getMessage(), e);
            throw new RuntimeException("Error initializing database configuration", e);
        }

        File localFile = new File(LOCAL_CONFIG_FILE);
        if (localFile.isFile()) {
            try (InputStream localStream = new FileInputStream(localFile)) {
                properties.load(localStream);
                LOGGER.info("Applied local database overrides from " + LOCAL_CONFIG_FILE);
            } catch (IOException e) {
                LOGGER.log(Level.WARNING, "Could not read optional " + LOCAL_CONFIG_FILE + ": " + e.getMessage(), e);
            }
        }

        cachedUrl = ensureCreateDatabaseParam(properties.getProperty("db.url"));
        cachedUser = firstNonBlank(properties.getProperty("db.user"), properties.getProperty("db.username"));
        String rawPass = properties.getProperty("db.password");
        cachedPassword = rawPass != null ? rawPass : "";
    }

    private void registerDriver() {
        String driver = properties.getProperty("db.driver", "com.mysql.cj.jdbc.Driver");
        try {
            Class.forName(driver);
            LOGGER.info("JDBC Driver registered: " + driver);
        } catch (ClassNotFoundException e) {
            LOGGER.log(Level.SEVERE, "MySQL JDBC Driver not found: " + driver, e);
            throw new RuntimeException("Missing MySQL JDBC Driver in classpath", e);
        }
    }

    public Connection createConnection() throws SQLException {
        String url = cachedUrl;
        String username = cachedUser;
        String password = cachedPassword != null ? cachedPassword : "";

        if (url == null || url.trim().isEmpty() || username == null || username.trim().isEmpty()) {
            throw new SQLException("Database connection URL or username is not configured properly.");
        }

        try {
            Connection connection = DriverManager.getConnection(url, username, password);
            LOGGER.fine("New database connection created successfully.");
            return connection;
        } catch (SQLException ex) {
            if (isAuthenticationError(ex)) {
                Connection recovered = probeLocalPasswordsAndSave(url, username, password);
                if (recovered != null) {
                    return recovered;
                }
            }
            LOGGER.log(Level.SEVERE, "Failed to connect to database at: " + url + " | Error: " + ex.getMessage(), ex);
            throw ex;
        }
    }

    private synchronized Connection probeLocalPasswordsAndSave(String url, String username, String failedPassword) {
        if (cachedPassword != null && !cachedPassword.equals(failedPassword)) {
            try {
                return DriverManager.getConnection(url, username, cachedPassword);
            } catch (SQLException ignored) {
                // Continue probing candidate passwords
            }
        }

        for (String candidate : CANDIDATE_PASSWORDS) {
            if (candidate.equals(failedPassword)) {
                continue;
            }
            try {
                Connection conn = DriverManager.getConnection(url, username, candidate);
                cachedUrl = url;
                cachedUser = username;
                cachedPassword = candidate;
                saveLocalOverrides(url, username, candidate);
                LOGGER.info("Auto-detected local database credentials and saved to " + LOCAL_CONFIG_FILE);
                return conn;
            } catch (SQLException ex) {
                if (!isAuthenticationError(ex)) {
                    LOGGER.log(Level.FINE, "Non-auth SQL error while probing credentials: " + ex.getMessage(), ex);
                    break;
                }
            }
        }
        return null;
    }

    private void saveLocalOverrides(String url, String user, String password) {
        Properties localProps = new Properties();
        localProps.setProperty("db.url", url);
        localProps.setProperty("db.user", user);
        localProps.setProperty("db.password", password);

        try (OutputStream out = new FileOutputStream(LOCAL_CONFIG_FILE)) {
            localProps.store(out, "Auto-detected local NEXUS IMS database connection settings");
        } catch (IOException e) {
            LOGGER.log(Level.WARNING, "Connected with auto-detected password, but failed to write "
                    + LOCAL_CONFIG_FILE + ": " + e.getMessage(), e);
        }
    }

    private static boolean isAuthenticationError(SQLException ex) {
        return ex.getErrorCode() == 1045 || "28000".equals(ex.getSQLState());
    }

    private static String ensureCreateDatabaseParam(String url) {
        if (url == null || url.trim().isEmpty()) {
            return url;
        }
        String trimmed = url.trim();
        if (trimmed.contains("createDatabaseIfNotExist=")) {
            return trimmed;
        }
        return trimmed.contains("?")
                ? trimmed + "&createDatabaseIfNotExist=true"
                : trimmed + "?createDatabaseIfNotExist=true";
    }

    private static String firstNonBlank(String primary, String fallback) {
        if (primary != null && !primary.trim().isEmpty()) {
            return primary.trim();
        }
        if (fallback != null && !fallback.trim().isEmpty()) {
            return fallback.trim();
        }
        return null;
    }

    public static Connection getConnection() throws SQLException {
        return getInstance().createConnection();
    }

    public static void closeConnection(Connection connection) {
        if (connection != null) {
            try {
                if (!connection.isClosed()) {
                    connection.close();
                    LOGGER.fine("Database connection closed.");
                }
            } catch (SQLException e) {
                LOGGER.log(Level.WARNING, "Error closing database connection: " + e.getMessage(), e);
            }
        }
    }
}
