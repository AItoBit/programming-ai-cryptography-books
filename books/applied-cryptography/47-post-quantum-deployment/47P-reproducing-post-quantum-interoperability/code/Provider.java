import java.nio.file.Files;
import java.nio.file.Path;
import java.security.KeyFactory;
import java.security.Security;
import java.security.Signature;
import java.security.SignatureException;
import java.security.spec.PKCS8EncodedKeySpec;
import java.security.spec.X509EncodedKeySpec;
import javax.crypto.KEM;
import javax.crypto.DecapsulateException;
import org.bouncycastle.jce.provider.BouncyCastleProvider;
import org.bouncycastle.jcajce.spec.ContextParameterSpec;

public final class Provider {
    static byte[] read(String path) throws Exception {
        return Files.readAllBytes(Path.of(path));
    }

    public static void main(String[] args) throws Exception {
        switch (args[0]) {
            case "decap" -> {
                var key = KeyFactory.getInstance("ML-KEM", "SunJCE")
                    .generatePrivate(new PKCS8EncodedKeySpec(read(args[1])));
                var decapsulator = KEM.getInstance("ML-KEM", "SunJCE").newDecapsulator(key);
                try {
                    Files.write(Path.of(args[3]), decapsulator.decapsulate(read(args[2])).getEncoded());
                } catch (DecapsulateException e) {
                    System.out.println("decapsulation-rejected");
                    System.exit(2);
                }
            }
            case "verify" -> {
                Security.addProvider(new BouncyCastleProvider());
                var key = KeyFactory.getInstance("ML-DSA-65", "BC")
                    .generatePublic(new X509EncodedKeySpec(read(args[1])));
                var verifier = Signature.getInstance("ML-DSA-65", "BC");
                verifier.initVerify(key);
                verifier.setParameter(new ContextParameterSpec(read(args[3])));
                verifier.update(read(args[2]));
                try {
                    System.out.println(verifier.verify(read(args[4])) ? "valid" : "invalid");
                } catch (SignatureException e) {
                    System.out.println("invalid");
                }
            }
            default -> throw new IllegalArgumentException("use decap or verify");
        }
    }
}
