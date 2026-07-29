import os
import jwt
from functools import wraps
from flask import request, jsonify

JWT_SECRET = os.environ.get("JWT_SECRET", "changez-cette-cle-en-prod")
JWT_ALGORITHM = "HS256"


def token_requis(f):
    """
    Décorateur — vérifie le JWT signé par notre backend.
    Injecte `user_id` dans les kwargs de la route protégée.
    """
    @wraps(f)
    def wrapper(*args, **kwargs):
        auth_header = request.headers.get("Authorization", "")

        if not auth_header.startswith("Bearer "):
            return jsonify({"erreur": "Token manquant"}), 401

        token = auth_header.split(" ")[1]

        try:
            payload = jwt.decode(token, JWT_SECRET, algorithms=[JWT_ALGORITHM])
            user_id = payload.get("sub")
            if not user_id:
                raise ValueError("sub manquant dans le token")

            kwargs["user_id"] = user_id
            return f(*args, **kwargs)

        except jwt.ExpiredSignatureError:
            return jsonify({"erreur": "Token expiré, veuillez vous reconnecter"}), 401
        except jwt.InvalidTokenError as e:
            return jsonify({"erreur": f"Token invalide : {str(e)}"}), 401

    return wrapper
