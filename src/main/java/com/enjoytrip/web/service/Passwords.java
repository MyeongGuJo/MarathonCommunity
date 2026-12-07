package com.enjoytrip.web.service;
import java.security.*;
import java.util.*;
import javax.crypto.SecretKeyFactory;
import javax.crypto.spec.PBEKeySpec;
public final class Passwords {
    private static final SecureRandom RANDOM=new SecureRandom();
    private static final int ITERATIONS=600_000;
    
    public static String token() { 
    	byte[] b=new byte[32]; 
    	RANDOM.nextBytes(b); 
    	return Base64.getUrlEncoder().withoutPadding().encodeToString(b); 
    }
    
    public static String digest(String token) {
        try { 
        	return HexFormat.of().formatHex(
        			MessageDigest.getInstance("SHA-256")
        			.digest(token.getBytes(java.nio.charset.StandardCharsets.UTF_8))
			); 
    	} catch (GeneralSecurityException e) { 
    		throw new IllegalStateException(e);
		}
    }
    
    public static void validate(String value) {
        if (value==null 
        		|| value.length()<8 
        		|| value.length()>128 
        		|| !value.matches("(?s).*[A-Za-z].*") 
        		|| !value.matches("(?s).*\\d.*")
    		)
            throw new IllegalArgumentException("비밀번호는 영문·숫자를 포함한 8~128자로 입력해 주세요.");
    }
    
    public static String hash(String password) { 
    	byte[] salt=new byte[16]; 
    	RANDOM.nextBytes(salt); 
    	return ITERATIONS
    			+":"
				+Base64.getEncoder().encodeToString(salt)
				+":"
				+Base64.getEncoder().encodeToString(derive(password,salt,ITERATIONS));
	}
    
    public static boolean matches(String password,String encoded) {
        if(password==null || password.length()>128) 
        	return false;
        String[] parts=encoded.split(":");
        return MessageDigest
        		.isEqual(
    				Base64.getDecoder().decode(parts[2]),
    				derive(password,Base64.getDecoder().decode(parts[1]),
    				Integer.parseInt(parts[0]))
				);
    }
    
    private static byte[] derive(String password,byte[] salt,int iterations) {
        PBEKeySpec spec=new PBEKeySpec(password.toCharArray(),salt,iterations,256);
        
        try { 
        	return SecretKeyFactory
        			.getInstance("PBKDF2WithHmacSHA256")
        			.generateSecret(spec)
        			.getEncoded();
        } catch (GeneralSecurityException e) {
        	throw new IllegalStateException(e);
    	} finally { 
    		spec.clearPassword(); 
		}
    }
}
